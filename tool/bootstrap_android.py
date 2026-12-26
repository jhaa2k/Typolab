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

# Android-native WebP encoding, independent of WebView.
activity=root/'android/app/src/main/kotlin/com/jhaa2k/typolab/MainActivity.kt'
activity.parent.mkdir(parents=True,exist_ok=True)
activity.write_text('''package com.jhaa2k.typolab
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private val storage by lazy { ExportStorage(this) }
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!storage.onActivityResult(requestCode, resultCode, data)) super.onActivityResult(requestCode, resultCode, data)
    }
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "typolab/export")
            .setMethodCallHandler { call, result ->
                if (call.method == "saveToDevice") {
                    storage.save(call.argument<String>("path"), call.argument<String>("name"), call.argument<String>("extension"), result)
                    return@setMethodCallHandler
                }
                if (call.method == "textOutline") {
                    val args = call.arguments as? Map<*, *>
                    if (args == null) {
                        result.error("OUTLINE", "Invalid text outline request", null)
                        return@setMethodCallHandler
                    }
                    Thread {
                        try {
                            val svg = TextOutline.build(this, args)
                            runOnUiThread { result.success(svg) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("OUTLINE", e.message, null) }
                        }
                    }.start()
                    return@setMethodCallHandler
                }
                if (call.method != "webp") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val bytes = call.argument<ByteArray>("png")
                if (bytes == null) {
                    result.error("NO_DATA", "Missing raster", null)
                    return@setMethodCallHandler
                }
                val quality = (call.argument<Int>("quality") ?: 95).coerceIn(0, 100)
                val lossless = call.argument<Boolean>("lossless") ?: false
                Thread {
                    var bitmap: Bitmap? = null
                    try {
                        val decoded = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                            ?: throw IllegalArgumentException("Invalid PNG")
                        bitmap = decoded
                        val format = if (Build.VERSION.SDK_INT >= 30) {
                            if (lossless) Bitmap.CompressFormat.WEBP_LOSSLESS else Bitmap.CompressFormat.WEBP_LOSSY
                        } else {
                            @Suppress("DEPRECATION")
                            Bitmap.CompressFormat.WEBP
                        }
                        val output = ByteArrayOutputStream()
                        if (!decoded.compress(format, quality, output)) throw IllegalStateException("WebP encoder failed")
                        val encoded = output.toByteArray()
                        runOnUiThread { result.success(encoded) }
                    } catch (e: Exception) {
                        runOnUiThread { result.error("ENCODE", e.message, null) }
                    } finally {
                        bitmap?.recycle()
                    }
                }.start()
            }
    }
}
''')

shutil.copy2(root/'tool/ExportStorage.kt', activity.parent/'ExportStorage.kt')
shutil.copy2(root/'tool/TextOutline.kt', activity.parent/'TextOutline.kt')
