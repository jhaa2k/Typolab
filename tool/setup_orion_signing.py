"""Create and back up the owner's production signing identity from their own PC.

Never print the private key, password, or base64. Requires JDK keytool, GitHub
CLI, and a GitHub login with repository admin access.
"""

from base64 import b64encode
from getpass import getpass
from hashlib import sha256
from pathlib import Path
import json
import os
import subprocess
import sys

REPO = "jhaa2k/Typolab"
ENVIRONMENT = "orion-production"
ALIAS = "typolab"
FIELDS = ("TYPOLAB_KEYSTORE_B64", "TYPOLAB_KEYSTORE_PASSWORD")
PIN = "TYPOLAB_SIGNER_SHA256"


def gh(*arguments, **kwargs):
    return subprocess.run(["gh", *arguments], check=True, **kwargs)


def api_json(endpoint):
    result = gh("api", endpoint, stdout=subprocess.PIPE)
    return json.loads(result.stdout)


def ensure_environment():
    base = f"repos/{REPO}/environments"
    endpoint = f"{base}/{ENVIRONMENT}"
    data = gh("api", "--paginate", base, "--jq", ".environments[].name", stdout=subprocess.PIPE)
    if ENVIRONMENT not in data.stdout.decode().splitlines():
        gh(
            "api", "--method", "PUT", endpoint, "--input", "-",
            input=json.dumps({"deployment_branch_policy": {
                "protected_branches": False, "custom_branch_policies": True,
            }}).encode(), stdout=subprocess.DEVNULL,
        )
        gh(
            "api", "--method", "POST", f"{endpoint}/deployment-branch-policies",
            "-f", "name=main", "-f", "type=branch", stdout=subprocess.DEVNULL,
        )
    config = api_json(endpoint).get("deployment_branch_policy") or {}
    result = api_json(f"{endpoint}/deployment-branch-policies?per_page=100")
    rules = [(r.get("type"), r.get("name")) for r in result.get("branch_policies", [])]
    if config.get("custom_branch_policies") is not True or rules != [("branch", "main")] or result.get("total_count") != 1:
        raise SystemExit(
            "No secrets uploaded. In GitHub Settings > Environments > orion-production, "
            "allow only Branch: main (not tags) and rerun the script."
        )


def main():
    if not sys.stdin.isatty():
        raise SystemExit("Run this from a private interactive terminal on your PC.")
    if len(sys.argv) != 2:
        raise SystemExit("Usage: python tool/setup_orion_signing.py PATH_TO_OWNER_KEY.p12")
    key = Path(sys.argv[1]).expanduser().resolve()
    if key.suffix.lower() not in {".p12", ".pfx"}:
        raise SystemExit("Pick a .p12 file outside the checkout to store your key.")
    checkout = Path(__file__).resolve().parents[1]
    if key.is_relative_to(checkout):
        raise SystemExit("The private key must stay outside the repository.")
    ensure_environment()
    opts = ("--repo", REPO, "--env", ENVIRONMENT)
    variables = json.loads(gh("variable", "list", *opts, "--json", "name", stdout=subprocess.PIPE).stdout)
    secrets = json.loads(gh("secret", "list", *opts, "--json", "name", stdout=subprocess.PIPE).stdout)
    if any(x["name"] == PIN for x in variables) or any(x["name"] in FIELDS for x in secrets):
        raise SystemExit("A signing setup already exists (possibly incomplete). No values replaced. Recover the original key; do not create another.")
    password = getpass("PKCS12 password (use a unique password, 16+ characters): ")
    if len(password) < 16 or not password.isprintable() or password != getpass("Confirm password: "):
        raise SystemExit("Password is too short, invalid, or did not match.")
    keyenv = dict(os.environ, TYPOLAB_LOCAL_KEY_PASSWORD=password)
    password_arg = ["-storepass:env", "TYPOLAB_LOCAL_KEY_PASSWORD"]
    if not key.exists():
        key.parent.mkdir(parents=True, exist_ok=True)
        os.umask(0o077)
        subprocess.run([
            "keytool", "-genkeypair", "-storetype", "PKCS12", "-keystore", str(key),
            *password_arg, "-alias", ALIAS, "-keyalg", "RSA", "-keysize", "3072",
            "-validity", "10000", "-dname", "CN=TypoLab Android Release, O=TypoLab"
        ], env=keyenv, check=True)
    cert = subprocess.run([
        "keytool", "-exportcert", "-storetype", "PKCS12", "-keystore", str(key),
        *password_arg, "-alias", ALIAS
    ], env=keyenv, check=True, stdout=subprocess.PIPE).stdout
    if not cert:
        raise SystemExit("The key could not provide a public certificate.")
    print("Public SHA-256:", sha256(cert).hexdigest())
    print("Back up the encrypted key file offline and store its password separately in your password manager.")
    if input("Type BACKED UP to provision GitHub Secrets now: ") != "BACKED UP":
        raise SystemExit("Keystore kept locally. No secrets uploaded.")
    gh("secret", "set", FIELDS[0], *opts, input=b64encode(key.read_bytes()))
    gh("secret", "set", FIELDS[1], *opts, input=password.encode())
    gh("variable", "set", PIN, *opts, input=sha256(cert).hexdigest().encode())
    print("Configured production signing. Start the stable workflow with publish unchecked.")


if __name__ == "__main__":
    main()
