# يضيف إعلانات AdMob لقالب أندرويد بتاع Godot وقت البناء
import pathlib, shutil, sys

root = pathlib.Path(sys.argv[1])  # android/build
here = pathlib.Path(__file__).resolve().parent

def sub(path, old, new):
    s = path.read_text()
    assert old in s, (str(path), old)
    path.write_text(s.replace(old, new, 1))

java = root / "src/com/godot/game"
shutil.copy(here / "AzAds.java", java / "AzAds.java")

sub(root / "AndroidManifest.xml", "</application>", '''    <meta-data
            android:name="com.google.android.gms.ads.APPLICATION_ID"
            android:value="ca-app-pub-7003615921265819~4041841143" />
        <meta-data
            android:name="org.godotengine.plugin.v2.AzAds"
            android:value="com.godot.game.AzAds" />
    </application>''')

sub(root / "build.gradle", "// Godot user plugins remote dependencies",
    'implementation "com.google.android.gms:play-services-ads:23.3.0"\n\n    // Godot user plugins remote dependencies')
print("AdMob patch ok")
