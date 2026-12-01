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

manifest_path.write_text(m, encoding='utf-8')
print('AndroidManifest.xml patched')

# ---------- app/build.gradle.kts ----------
gradle_path = root / 'app' / 'build.gradle.kts'
g = gradle_path.read_text(encoding='utf-8')

if 'isCoreLibraryDesugaringEnabled' not in g:
    if 'compileOptions {' not in g:
        sys.exit('build.gradle.kts: compileOptions block not found')
    g = g.replace('compileOptions {',
                  'compileOptions {\n        isCoreLibraryDesugaringEnabled = true',
                  1)

if 'desugar_jdk_libs' not in g:
    g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")\n}\n'

gradle_path.write_text(g, encoding='utf-8')
print('build.gradle.kts patched')
