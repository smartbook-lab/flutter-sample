from pathlib import Path
import plistlib
import xml.etree.ElementTree as ET
root=Path(__file__).resolve().parents[1]
android=root/'android/app/src/main/AndroidManifest.xml'
if not android.exists():raise SystemExit('Run flutter create --project-name smartbook_flutter_sample --org com.smartbook.samples --platforms ios,android . first')
ns='http://schemas.android.com/apk/res/android'
ET.register_namespace('android',ns)
tree=ET.parse(android);manifest=tree.getroot();app=manifest.find('application');activity=app.find('activity')
app.set('{'+ns+'}usesCleartextTraffic','false');app.set('{'+ns+'}allowBackup','false')
if not any(item.get('{'+ns+'}name')=='android.permission.INTERNET' for item in manifest.findall('uses-permission')):ET.SubElement(manifest,'uses-permission',{'{'+ns+'}name':'android.permission.INTERNET'})
if not any(item.get('{'+ns+'}name')=='flutter_deeplinking_enabled' for item in activity.findall('meta-data')):ET.SubElement(activity,'meta-data',{'{'+ns+'}name':'flutter_deeplinking_enabled','{'+ns+'}value':'false'})
if not any(data.get('{'+ns+'}scheme')=='smartbook-flutter-sample' for item in activity.findall('intent-filter') for data in item.findall('data')):
 filt=ET.SubElement(activity,'intent-filter')
 ET.SubElement(filt,'action',{'{'+ns+'}name':'android.intent.action.VIEW'})
 for category in ['android.intent.category.DEFAULT','android.intent.category.BROWSABLE']:ET.SubElement(filt,'category',{'{'+ns+'}name':category})
 ET.SubElement(filt,'data',{'{'+ns+'}scheme':'smartbook-flutter-sample','{'+ns+'}host':'auth','{'+ns+'}path':'/complete'})
tree.write(android,encoding='unicode')
f=root/'ios/Runner/Info.plist'
with f.open('rb') as stream:data=plistlib.load(stream)
data['FlutterDeepLinkingEnabled']=False
data['CFBundleURLTypes']=[{'CFBundleURLSchemes':['smartbook-flutter-sample']}]
with f.open('wb') as stream:plistlib.dump(data,stream)
print('Configured Android and iOS handoff schemes; HTTPS backend required.')
