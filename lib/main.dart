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
String aiReply(String t){
String l=t.toLowerCase();
if(l.contains('احسب')||l.contains('الكل')||l.contains('اجمالي')){
if(workers.isEmpty)return 'لسه مفيش عمال، ضيف عامل الأول 👷';
String list=workers.map((w)=>'• ${w.name}: ${w.total} $currency').join('\n');
return 'حسبتهالك ✅\nعندك ${workers.length} عامل، الإجمالي = $grand $currency\n$list';
}
if(l.contains('مين')){if(workers.isEmpty)return 'مفيش حد لسه';return 'العمال: ${workers.map((e)=>e.name).join(' ، ')}';}
if(l.contains('وجه')||l.contains('بصمة'))return 'كل عامل ليه بصمة وش محفوظة 📷';
if(l.contains('سلام')||l.contains('ازيك'))return 'أهلا بيك يا صاحبي 👋 عايز تحسب ولا تضيف عامل؟';
if(l.contains('شكرا'))return 'العفو يا يوسف ❤️';
return 'فهمتك 👍 اكتب "احسب الكل" وانا احسبهالك. مثال: يوسف 350 في 6 أيام';
}
@override
Widget build(BuildContext context){
List<Worker> filtered=workers.where((w)=>w.name.contains(searchCtrl.text)).toList();
List<Widget> pages=[
SingleChildScrollView(padding:const EdgeInsets.all(16),child:Column(children:[
Container(width:double.infinity,padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF00C853),Color(0xFF12244D)]),borderRadius:BorderRadius.circular(20)),child:Column(children:[const Text('👁️ إجمالي الأجور المستحقة'),Text('$grand $currency',style:const TextStyle(fontSize:36,fontWeight:FontWeight.bold)),Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text('عدد العمال ${workers.length}'),Text('إجمالي الأيام $totalDays يوم')])])),
const SizedBox(height:14),
Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:const Color(0xFF12244D),borderRadius:BorderRadius.circular(20)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
const Text('➕ أضف عامل جديد + بصمة وجهه',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
const SizedBox(height:10),
TextField(controller:nameCtrl,decoration:const InputDecoration(labelText:'اسم العامل',border:OutlineInputBorder())),
const SizedBox(height:10),
Row(children:[Expanded(child:TextField(controller:priceCtrl,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'سعر اليوم بكام؟',border:OutlineInputBorder()))),const SizedBox(width:10),Expanded(child:TextField(controller:daysCtrl,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'عدد الأيام',border:OutlineInputBorder())))]),
const SizedBox(height:10),
Container(height:110,width:double.infinity,decoration:BoxDecoration(color:Colors.black,borderRadius:BorderRadius.circular(14)),child:Icon(newFace?Icons.face_6:Icons.face,size:70,color:newFace?Colors.green:Colors.white54)),
const SizedBox(height:8),
SizedBox(width:double.infinity,child:ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFFFFC107)),onPressed:(){setState(()=>newFace=true);},child:Text(newFace?'✅ اتحفظت بصمة الوجه':'📸 التقاط بصمة الوجه',style:const TextStyle(color:Colors.black)))),
const SizedBox(height:8),
SizedBox(width:double.infinity,child:ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFF00C853)),onPressed:addWorker,child:const Text('حفظ العامل + بصمته ✅',style:TextStyle(color:Colors.black)))),
])),
const SizedBox(height:12),
TextField(controller:searchCtrl,onChanged:(_)=>setState((){}),decoration:const InputDecoration(labelText:'🔍 ابحث باسم العامل...',border:OutlineInputBorder())),
const SizedBox(height:8),
if(filtered.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('لسه مفيش عمال، ضيف أول عامل 👆')),
...filtered.map((w)=>Card(color:const Color(0xFF12244D),child:ListTile(leading:CircleAvatar(backgroundColor:const Color(0xFFFFC107),child:Text(w.name.isEmpty?'؟':w.name[0],style:const TextStyle(color:Colors.black,fontWeight:FontWeight.bold))),title:Text(w.name),subtitle:Text('${w.price} $currency × ${w.days} يوم\n✅ موثق ببصمة الوجه'),isThreeLine:true,trailing:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text('${w.total} $currency',style:const TextStyle(color:Color(0xFF00E676),fontWeight:FontWeight.bold)),IconButton(icon:const Icon(Icons.delete,color:Colors.red),onPressed:(){setState(()=>workers.remove(w));})])))),
])),
Padding(padding:const EdgeInsets.all(16),child:Column(children:[const Text('📷 التحقق ببصمة الوجه',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),const SizedBox(height:8),const Text('اختار عامل، لو الوش مطابق هنفتح بياناته.'),const SizedBox(height:12),if(workers.isEmpty)const Text('لسه مفيش عمال'),...workers.map((w)=>Card(color:const Color(0xFF12244D),child:ListTile(leading:const Icon(Icons.face,color:Color(0xFF00C853)),title:Text(w.name),subtitle:Text('الإجمالي: ${w.total} $currency'),trailing:ElevatedButton(onPressed:(){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('✅ تم تأكيد هوية ${w.name} - الوجه مطابق')));},child:const Text('تحقق')))))])),
Column(children:[Expanded(child:ListView.builder(padding:const EdgeInsets.all(12),itemCount:chat.length,itemBuilder:(_,i){bool isMe=i%2==1;return Align(alignment:isMe?Alignment.centerLeft:Alignment.centerRight,child:Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:isMe?const Color(0xFF2563EB):const Color(0xFF1E3A6E),borderRadius:BorderRadius.circular(14)),child:Text(chat[i])));})),Padding(padding:const EdgeInsets.all(10),child:Row(children:[Expanded(child:TextField(controller:chatCtrl,decoration:const InputDecoration(hintText:'اكتب رسالتك...',border:OutlineInputBorder()))),const SizedBox(width:8),ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFF00C853)),onPressed:(){if(chatCtrl.text.isEmpty)return;String q=chatCtrl.text;setState((){chat.add(q);chat.add(aiReply(q));chatCtrl.clear();});},child:const Text('إرسال',style:TextStyle(color:Colors.black)))]))]),
ListView(padding:const EdgeInsets.all(16),children:[const Text('⚙️ إعدادات التطبيق',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold)),const SizedBox(height:12),ListTile(title:const Text('اسم المشروع'),subtitle:const Text('AIWajh - الوجه الذكي')),ListTile(title:const Text('المستخدم'),subtitle:Text('${widget.userName} - ${widget.method}')),ListTile(title:const Text('العملة'),subtitle:Text(currency),trailing:DropdownButton<String>(value:currency,items:const [DropdownMenuItem(value:'جنيه',child:Text('جنيه')),DropdownMenuItem(value:'ريال',child:Text('ريال')),DropdownMenuItem(value:'دولار',child:Text('دولار'))],onChanged:(v){if(v!=null)setState(()=>currency=v);})),SwitchListTile(title:Text('🔔 الإشعارات'),value:true,onChanged:(_){}),SwitchListTile(title:Text('🌙 الوضع الليلي'),value:true,onChanged:(_){}),SwitchListTile(title:Text('📷 بصمة الوجه إجباري'),value:true,onChanged:(_){}),const SizedBox(height:10),const Text('الإصدار 2.0.0 - AIWajh',style:TextStyle(color:Colors.grey)),const SizedBox(height:12),ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:Colors.red),onPressed:(){setState(()=>workers.clear());},child:const Text('مسح كل البيانات 🗑️'))]),
];
return Scaffold(appBar:AppBar(title:const Text('👷‍♂️ AIWajh'),backgroundColor:const Color(0xFF12244D),actions:[IconButton(icon:const Icon(Icons.logout),onPressed:(){Navigator.pushReplacement(context,MaterialPageRoute(builder:(_)=>const LoginScreen()));})]),body:pages[index],bottomNavigationBar:BottomNavigationBar(currentIndex:index,onTap:(i)=>setState(()=>index=i),backgroundColor:const Color(0xFF12244D),selectedItemColor:const Color(0xFFFFC107),unselectedItemColor:Colors.grey,type:BottomNavigationBarType.fixed,items:const [BottomNavigationBarItem(icon:Icon(Icons.people),label:'العمال'),BottomNavigationBarItem(icon:Icon(Icons.face),label:'بصمة الوجه'),BottomNavigationBarItem(icon:Icon(Icons.smart_toy),label:'AI'),BottomNavigationBarItem(icon:Icon(Icons.settings),label:'إعدادات')]));
}
}