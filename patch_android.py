#!/usr/bin/env python3
"""Patches the flutter-create-generated Android project:
- app label in Arabic
- notification/alarm permissions + flutter_local_notifications receivers
- core library desugaring (required by flutter_local_notifications)
"""
import pathlib
import sys

root = pathlib.Path('android')

# ---------- AndroidManifest.xml ----------
manifest_path = root / 'app' / 'src' / 'main' / 'AndroidManifest.xml'
m = manifest_path.read_text(encoding='utf-8')

m = m.replace('android:label="quran_app"', 'android:label="القرآن الكريم"')

permissions = """    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <uses-permission android:name="android.permission.WAKE_LOCK"/>
    <uses-permission android:name="android.permission.VIBRATE"/>
"""
if 'POST_NOTIFICATIONS' not in m:
    m = m.replace('<application', permissions + '    <application', 1)

receivers = """        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
            </intent-filter>
        </receiver>
    </application>"""
if 'ScheduledNotificationReceiver' not in m:
    if '</application>' not in m:
        sys.exit('AndroidManifest.xml: </application> not found')
    m = m.replace('</application>', receivers, 1)

# Disable Impeller (known white-screen rendering failures on some
# MediaTek/XOS devices); the classic Skia renderer is used instead.
impeller_off = ('        <meta-data android:name="io.flutter.embedding.'
                'android.EnableImpeller" android:value="false" />\n'
                '    </application>')
if 'EnableImpeller' not in m:
    m = m.replace('</application>', impeller_off, 1)

manifest_path.write_text(m, encoding='utf-8')
print('AndroidManifest.xml patched')

# ---------- app build.gradle (.kts or Groovy) ----------
kts_path = root / 'app' / 'build.gradle.kts'
groovy_path = root / 'app' / 'build.gradle'
if kts_path.exists():
    gradle_path, kts = kts_path, True
elif groovy_path.exists():
    gradle_path, kts = groovy_path, False
else:
    sys.exit('no app build.gradle found')
g = gradle_path.read_text(encoding='utf-8')

if 'desugar' not in g:
    enable_line = ('isCoreLibraryDesugaringEnabled = true' if kts
                   else 'coreLibraryDesugaringEnabled true')
    if 'compileOptions {' in g:
        g = g.replace('compileOptions {',
                      'compileOptions {\n        ' + enable_line, 1)
    else:
        g += ('\nandroid {\n    compileOptions {\n        ' + enable_line +
              '\n    }\n}\n')
    dep = ('coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")'
           if kts else
           "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'")
    g += '\ndependencies {\n    ' + dep + '\n}\n'

gradle_path.write_text(g, encoding='utf-8')
print(f'{gradle_path.name} patched')
