from pathlib import Path
import subprocess, tempfile, shutil, re
root=Path(__file__).resolve().parents[1]
if not (root/'android/app/src/main/AndroidManifest.xml').exists():
    with tempfile.TemporaryDirectory() as tmp:
        app=Path(tmp)/'typolab'
        subprocess.run(['flutter','create','--platforms=android','--org','com.jhaa2k','--project-name','typolab','--no-pub',str(app)],check=True)
        shutil.copytree(app/'android',root/'android',dirs_exist_ok=True)
        shutil.copy2(app/'.metadata',root/'.metadata')
res=root/'android/app/src/main/res'
drawable=res/'drawable'
drawable.mkdir(parents=True,exist_ok=True)
mark='''<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
<path android:fillColor="#B9F56A" android:pathData="M0,0H108V108H0Z"/>
<path android:fillColor="#101215" android:pathData="M27,29H81V40H60V79H49V40H27Z"/>
<path android:fillColor="#101215" android:pathData="M79,70a6,6 0,1 0,0 12a6,6 0,1 0,0 -12"/>
</vector>'''
(drawable/'typolab_mark.xml').write_text(mark)
for folder in ['drawable','drawable-v21']:
    target=res/folder
    target.mkdir(exist_ok=True)
    (target/'launch_background.xml').write_text('''<layer-list xmlns:android="http://schemas.android.com/apk/res/android"><item android:drawable="@android:color/black"/><item android:width="92dp" android:height="92dp" android:gravity="center" android:drawable="@drawable/typolab_mark"/></layer-list>''')
manifest=root/'android/app/src/main/AndroidManifest.xml'
s=manifest.read_text()
s=re.sub(r'android:label="[^"]+"','android:label="TypoLab"',s)
s=s.replace('@mipmap/ic_launcher','@drawable/typolab_mark')
manifest.write_text(s)
for qualifier in ['values-v31','values-night-v31']:
    folder=res/qualifier;folder.mkdir(exist_ok=True)
    (folder/'styles.xml').write_text('''<resources><style name="LaunchTheme" parent="@android:style/Theme.Material.NoActionBar"><item name="android:windowSplashScreenBackground">#101215</item><item name="android:windowSplashScreenAnimatedIcon">@drawable/typolab_mark</item><item name="android:windowLightStatusBar">false</item></style><style name="NormalTheme" parent="@android:style/Theme.Material.NoActionBar"><item name="android:windowBackground">#101215</item></style></resources>''')
