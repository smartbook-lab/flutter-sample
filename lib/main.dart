import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:app_links/app_links.dart';

const backend=String.fromEnvironment('BACKEND_URL',defaultValue:'https://YOUR-SAMPLE-BACKEND.example');
const secure=FlutterSecureStorage();
String b64(List<int> bytes)=>base64UrlEncode(bytes).replaceAll('=','');
void main()=>runApp(const MaterialApp(home:SmartbookSample()));
class SmartbookSample extends StatefulWidget {const SmartbookSample({super.key});@override State<SmartbookSample> createState()=>_SampleState();}
class _SampleState extends State<SmartbookSample> {
 Map<String,dynamic>? user,payment;String error='';bool busy=false,completing=false;
 final links=AppLinks();StreamSubscription<Uri>? subscription;
 @override void initState(){super.initState();subscription=links.uriLinkStream.listen((uri)=>run(()=>complete(uri)));run(()async{final token=await secure.read(key:'session');if(token!=null){final me=await api('/api/me',token:token);if(mounted)setState(()=>user=Map<String,dynamic>.from(me['user']));}final initial=await links.getInitialLink();if(initial!=null)await complete(initial);});}
 @override void dispose(){subscription?.cancel();super.dispose();}
 Future<Map<String,dynamic>> api(String path,{Map<String,dynamic>? body,String? token})async {
  final origin=Uri.parse(backend);if(origin.scheme!='https')throw Exception('Configure an HTTPS sample backend');
  final client=http.Client();try{final request=http.Request(body==null?'GET':'POST',origin.resolve(path))..followRedirects=false;request.headers.addAll({'Accept':'application/json','Content-Type':'application/json',if(token!=null)'Authorization':'Bearer $token'});if(body!=null)request.body=jsonEncode(body);final stream=await client.send(request).timeout(const Duration(seconds:10));final response=await http.Response.fromStream(stream).timeout(const Duration(seconds:10));final data=Map<String,dynamic>.from(jsonDecode(response.body));if(response.statusCode<200||response.statusCode>=300){if(response.statusCode==401){await secure.delete(key:'session');if(mounted)setState(()=>user=null);}throw Exception(data['error']??'Request failed');}return data;}finally{client.close();}
 }
 Future<void> run(Future<void> Function() fn)async{if(mounted)setState((){busy=true;error='';});try{await fn();}catch(e){if(mounted)setState(()=>error=e.toString());}finally{if(mounted)setState(()=>busy=false);}}
 Future<void> login()async {
  final random=Random.secure(),verifier=b64(List<int>.generate(32,(_)=>random.nextInt(256))),challenge=b64(sha256.convert(utf8.encode(verifier)).bytes);
  final start=await api('/mobile/start',body:{'code_challenge':challenge});final uri=Uri.parse(start['login_url']);if(uri.origin!=Uri.parse(backend).origin||uri.path!='/mobile/login')throw Exception('Unexpected login URL');
  await secure.write(key:'flow',value:jsonEncode({'request_id':start['request_id'],'verifier':verifier}));if(!await launchUrl(uri,mode:LaunchMode.externalApplication))throw Exception('Could not open system browser');
 }
 Future<void> complete(Uri uri)async {
  if(completing)return;completing=true;try{if(uri.scheme!='smartbook-flutter-sample'||uri.host!='auth'||uri.path!='/complete')throw Exception('Unexpected login redirect');final saved=await secure.read(key:'flow');if(saved==null)throw Exception('Login expired');final flow=Map<String,dynamic>.from(jsonDecode(saved));if(uri.queryParameters['handoff']!=flow['request_id'])throw Exception('Login handoff mismatch');final result=await api('/mobile/complete',body:flow);await secure.write(key:'session',value:result['session_token']);await secure.delete(key:'flow');if(mounted)setState(()=>user=Map<String,dynamic>.from(result['user']));}finally{completing=false;}
 }
 Future<void> checkout()async {final token=await secure.read(key:'session');if(token==null)throw Exception('Sign in first');final result=await api('/api/checkout',body:{},token:token);if(mounted)setState(()=>payment=result);}
 Future<void> refresh()async {final token=await secure.read(key:'session');final result=await api('/api/payments/${payment!['payment_id']}',token:token);if(mounted)setState(()=>payment=result);}
 Future<void> logout()async {final token=await secure.read(key:'session');await api('/api/logout',body:{},token:token);await secure.delete(key:'session');if(mounted)setState((){user=null;payment=null;});}
 @override Widget build(BuildContext context){final qr=payment?['qr_data_url'] as String?,link=payment?['app_url'] as String?;return Scaffold(appBar:AppBar(title:const Text('Smartbook + SmarteePay')),body:ListView(padding:const EdgeInsets.all(24),children:[const Text('App secrets stay on the backend. Approve identity and checkout in Smartbook.'),if(error.isNotEmpty)Text(error,style:const TextStyle(color:Colors.red)),if(user==null)FilledButton(onPressed:busy?null:()=>run(login),child:const Text('Login with Smartbook'))else ...[Text('Signed in: ${user!['name']??user!['sub']}'),FilledButton(onPressed:busy?null:()=>run(checkout),child:const Text('Pay LKR 10.00 with SmarteePay')),TextButton(onPressed:busy?null:()=>run(logout),child:const Text('Sign out'))],if(payment!=null)...[Text('${payment!['mode']} · ${payment!['status']}'),if(qr!=null&&RegExp(r'^data:image/png;base64,[A-Za-z0-9+/=]+$').hasMatch(qr))Image.memory(base64Decode(qr.substring(22)),width:280,height:280,semanticLabel:'Approve checkout in Smartbook'),if(link!=null&&link.startsWith('sbapp://service/auth-service/'))TextButton(onPressed:()=>launchUrl(Uri.parse(link),mode:LaunchMode.externalApplication),child:const Text('Approve in Smartbook')),TextButton(onPressed:busy?null:()=>run(refresh),child:const Text('Refresh payment status'))]]));}
}
