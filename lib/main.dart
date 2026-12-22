import 'package:flutter/material.dart';
void main(){runApp(const AIWajhApp());}
class AIWajhApp extends StatelessWidget{
const AIWajhApp({super.key});
@override
Widget build(BuildContext context){
return MaterialApp(debugShowCheckedModeBanner:false,title:'AIWajh',theme:ThemeData(brightness:Brightness.dark,scaffoldBackgroundColor:const Color(0xFF0A1633),primaryColor:const Color(0xFF00C853),useMaterial3:true),home:const LoginScreen());
}
}
class Worker{
String name;double price;int days;bool face;
Worker({required this.name,required this.price,required this.days,this.face=false});
double get total=>price*days;
}
List<Worker> workers=[];
class LoginScreen extends StatefulWidget{const LoginScreen({super.key});@override State<LoginScreen> createState()=>_LoginScreenState();}
class _LoginScreenState extends State<LoginScreen>{
final nameCtrl=TextEditingController(text:'يوسف');
bool faceOk=false;
void go(String m){Navigator.pushReplacement(context,MaterialPageRoute(builder:(_)=>HomeScreen(userName:nameCtrl.text.isEmpty?'يوسف':nameCtrl.text,method:m)));}
@override
Widget build(BuildContext context){
return Scaffold(body:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Column(children:[
const SizedBox(height:20),
const Text('👷‍♂️',style:TextStyle(fontSize:80)),
const Text('AIWajh',style:TextStyle(fontSize:42,fontWeight:FontWeight.bold,color:Color(0xFFFFC107))),
const Text('الوجه الذكي',style:TextStyle(fontSize:22)),
const Text('حاسبة أجور العمال ببصمة الوجه',style:TextStyle(color:Colors.grey)),
const SizedBox(height:16),
Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:const Color(0xFF12244D),borderRadius:BorderRadius.circular(20),border:Border.all(color:const Color(0xFFFFC107))),child:Column(children:[
const Text('📷 بصمة الوجه',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
const SizedBox(height:10),
Container(height:150,width:double.infinity,decoration:BoxDecoration(color:Colors.black,borderRadius:BorderRadius.circular(16)),child:Icon(faceOk?Icons.face_6:Icons.face,size:90,color:faceOk?Colors.green:Colors.white54)),
const SizedBox(height:8),
Text(faceOk?'✅ تم التعرف على الوجه':'حط وشك قدام الكاميرا',style:TextStyle(color:faceOk?Colors.green:Colors.white)),
const SizedBox(height:10),
SizedBox(width:double.infinity,child:ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFF00C853)),onPressed:(){setState(()=>faceOk=true);},child:const Text('📷 تشغيل الكاميرا',style:TextStyle(color:Colors.black)))),
const SizedBox(height:8),
SizedBox(width:double.infinity,child:ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFFFFC107)),onPressed:(){if(!faceOk){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('شغل الكاميرا الأول 📷')));return;}go('بصمة الوجه ✅');},child:const Text('✅ دخول ببصمة الوجه',style:TextStyle(color:Colors.black)))),
])),
const SizedBox(height:14),
TextField(controller:nameCtrl,decoration:const InputDecoration(labelText:'اسمك',border:OutlineInputBorder(),prefixIcon:Icon(Icons.person))),
const SizedBox(height:10),
SizedBox(width:double.infinity,child:ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:Colors.white),onPressed:()=>go('Google'),child:const Text('G  الدخول بحساب جوجل',style:TextStyle(color:Colors.black)))),
const SizedBox(height:8),
SizedBox(width:double.infinity,child:ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:Color(0xFF1877F2)),onPressed:()=>go('Facebook'),child:const Text('f  الدخول بحساب فيسبوك',style:TextStyle(color:Colors.white)))),
const SizedBox(height:8),
SizedBox(width:double.infinity,child:OutlinedButton(onPressed:()=>go('ضيف'),child:const Text('الدخول كضيف'))),
])));}}
class HomeScreen extends StatefulWidget{final String userName;final String method;const HomeScreen({super.key,required this.userName,required this.method});@override State<HomeScreen> createState()=>_HomeScreenState();}
class _HomeScreenState extends State<HomeScreen>{
int index=0;
final nameCtrl=TextEditingController();
final priceCtrl=TextEditingController();
final daysCtrl=TextEditingController();
final searchCtrl=TextEditingController();
final chatCtrl=TextEditingController();
List<String> chat=['أهلا بيك يا يوسف 👋 أنا مساعد AIWajh. اكتب "احسب الكل" وانا احسبهالك.'];
bool newFace=false;
String currency='جنيه';
double get grand=>workers.fold(0,(s,w)=>s+w.total);
int get totalDays=>workers.fold(0,(s,w)=>s+w.days);
void addWorker(){
if(nameCtrl.text.isEmpty||priceCtrl.text.isEmpty||daysCtrl.text.isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('اكتب الاسم والسعر والأيام')));return;}
if(!newFace){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('⚠️ لازم تلتقط بصمة الوجه الأول')));return;}
setState((){workers.add(Worker(name:nameCtrl.text,price:double.tryParse(priceCtrl.text)??0,days:int.tryParse(daysCtrl.text)??0,face:true));nameCtrl.clear();priceCtrl.clear();daysCtrl.clear();newFace=false;});
ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('✅ اتحفظ العامل ببصمة وشه')));
}
String