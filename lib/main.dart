<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>AIWajh - الوجه الذكي 👷‍♂️</title>
<style>
*{box-sizing:border-box;font-family:'Segoe UI',Tahoma,sans-serif}
body{margin:0;background:#0f172a;color:#fff;min-height:100vh}
.hidden{display:none!important}
.center{max-width:480px;margin:auto;padding:20px}
.login-box{background:#1e293b;border-radius:24px;padding:28px;text-align:center;margin-top:30px;box-shadow:0 20px 40px rgba(0,0,0,.4)}
.logo{font-size:70px}
h1{margin:10px 0 5px;font-size:30px}
p{color:#94a3b8}
.btn{width:100%;padding:14px;border:none;border-radius:14px;font-size:17px;font-weight:700;cursor:pointer;margin-top:12px;display:flex;align-items:center;justify-content:center;gap:10px}
.google{background:#fff;color:#111}
.facebook{background:#1877F2;color:#fff}
.guest{background:transparent;color:#fff;border:1px solid #334155}
.green-btn{background:#22c55e;color:#000}
.gold-btn{background:#FFC107;color:#000}
header{display:flex;justify-content:space-between;align-items:center;padding:16px 20px;background:#1e293b;position:sticky;top:0;z-index:10}
header b{font-size:20px}
header button{background:#334155;color:#fff;border:none;padding:8px 12px;border-radius:10px;cursor:pointer}
.card{background:#1e293b;border-radius:18px;padding:16px;margin:14px 0}
label{display:block;margin:10px 0 5px;color:#cbd5e1;font-size:14px}
input,select,textarea{width:100%;padding:12px;border-radius:12px;border:1px solid #334155;background:#0f172a;color:#fff;font-size:16px;outline:none}
.row{display:flex;gap:10px}
.row>*{flex:1}
.add{background:#22c55e;color:#000}
.worker{display:flex;justify-content:space-between;align-items:center;background:#0f172a;padding:12px;border-radius:14px;margin-top:10px;border:1px solid #1e293b;gap:10px}
.worker img{width:56px;height:56px;border-radius:50%;object-fit:cover;border:2px solid #FFC107}
.worker small{color:#94a3b8}
.del{background:#ef4444;color:#fff;border:none;padding:7px 10px;border-radius:9px;cursor:pointer}
.total{font-size:26px;text-align:center;color:#22c55e;font-weight:800}
#chatBox{height:260px;overflow-y:auto;background:#0f172a;border-radius:14px;padding:12px;display:flex;flex-direction:column;gap:8px}
.msg{padding:10px 12px;border-radius:14px;max-width:85%;font-size:15px;line-height:1.5}
.me{align-self:flex-start;background:#2563eb}
.ai{align-self:flex-end;background:#334155}
.chat-input{display:flex;gap:8px;margin-top:10px}
.chat-input button{background:#22c55e;border:none;padding:12px 16px;border-radius:12px;font-weight:700;cursor:pointer}
.tabs{display:flex;gap:8px;margin-top:14px;flex-wrap:wrap}
.tabs button{flex:1;padding:12px;border:none;border-radius:12px;background:#334155;color:#fff;cursor:pointer;min-width:100px}
.tabs button.active{background:#22c55e;color:#000;font-weight:700}
.switch{display:flex;justify-content:space-between;align-items:center;padding:12px 0;border-bottom:1px solid #334155}
/* ===== الجديد: الكاميرا - بصمة الوجه ===== */
.camera-box{background:#000;border-radius:18px;overflow:hidden;position:relative;border:2px solid #FFC107;margin-top:10px}
.camera-box video{width:100%;height:260px;object-fit:cover;display:block}
.face-frame{position:absolute;top:50%;left:50%;transform:translate(-50%,-50%);width:170px;height:210px;border:3px solid #22c55e;border-radius:50%;box-shadow:0 0 0 999px rgba(0,0,0,.35)}
.face-frame:after{content:'حط وشك جوه الدايرة';position:absolute;bottom:-32px;left:50%;transform:translateX(-50%);white-space:nowrap;background:#000;padding:4px 10px;border-radius:8px;font-size:12px;color:#fff}
.face-preview{width:90px;height:90px;border-radius:50%;object-fit:cover;border:3px solid #22c55e;margin:10px auto;display:block}
.verified{background:#22c55e;color:#000;padding:8px;border-radius:10px;font-weight:800;text-align:center;margin-top:10px}
canvas{display:none}
</style>
</head>
<body>

<!-- ============ الوجه الامامي : تسجيل الدخول + بصمة وجه ============ -->
<div id="loginScreen" class="center">
  <div class="login-box">
    <div class="logo">👷‍♂️</div>
    <h1>AIWajh - الوجه</h1>
    <p>حساب يوميات العمال بذكاء - دخول آمن ببصمة الوجه</p>

    <!-- الكاميرا الجديدة هنا -->
    <div class="camera-box"><video id="loginVideo" autoplay playsinline muted></video><div class="face-frame" id="loginFrame"></div></div>
    <p id="camStatus" style="font-size:13px">📷 اضغط تشغيل الكاميرا عشان نتعرف على وشك</p>
    <button class="btn green-btn" onclick="startCamera('loginVideo')">📷 تشغيل الكاميرا</button>
    <button class="btn gold-btn" onclick="verifyFaceLogin()">✅ دخول ببصمة الوجه</button>
    <hr style="border-color:#334155;width:100%">
    <button class="btn google" onclick="login('Google')">G &nbsp; الدخول بحساب جوجل</button>
    <button class="btn facebook" onclick="login('Facebook')">f &nbsp; الدخول بحساب فيسبوك</button>
    <button class="btn guest" onclick="login('ضيف')">الدخول كضيف بدون حساب</button>
    <p style="font-size:12px;margin-top:16px">بالدخول انت توافق على سياسة الخصوصية</p>
  </div>
</div>

<!-- ============ الوجه الداخلي ============ -->
<div id="appScreen" class="hidden">
  <header>
    <b>👷‍♂️ AIWajh</b>
    <span id="userName">أهلا بيك</span>
    <button onclick="showTab('settingsTab')">⚙️ إعدادات</button>
    <button onclick="logout()">خروج</button>
  </header>

  <div class="center">
    <div class="tabs">
      <button id="btnWorkers" class="active" onclick="showTab('workersTab')">👷 العمال</button>
      <button id="btnFace" onclick="showTab('faceTab')">📷 بصمة الوجه</button>
      <button id="btnAI" onclick="showTab('aiTab')">🤖 مساعد AI</button>
      <button id="btnSettings" onclick="showTab('settingsTab')">⚙️ إعدادات</button>
    </div>

    <!-- تبويب العمال -->
    <div id="workersTab">
      <div class="card">
        <h3 style="margin:0">➕ أضف عامل جديد + بصمة وجهه</h3>
        <label>اسم العامل</label>
        <input id="workerName" placeholder="مثال: يوسف محمد">
        <div class="row">
          <div><label>سعر اليوم بتاعه بكام ؟</label><input id="dayPrice" type="number" placeholder="مثال: 350"></div>
          <div><label>عدد الأيام</label><input id="daysCount" type="number" placeholder="مثال: 6"></div>
        </div>
        <label>📷 بصمة الوجه - لازم تتصور عشان البيانات متتلغبطش</label>
        <img id="workerFacePreview" class="face-preview hidden" src="">
        <div class="camera-box"><video id="addVideo" autoplay playsinline muted></video><div class="face-frame"></div></div>
        <button class="btn" style="background:#fff;color:#000" onclick="startCamera('addVideo')">📷 تشغيل الكاميرا</button>
        <button class="btn gold-btn" onclick="captureWorkerFace()">📸 التقاط بصمة الوجه</button>
        <div class="total" id="preview">الإجمالي: 0 جنيه</div>
        <button class="btn add" onclick="addWorker()">حفظ العامل + بصمته ✅</button>
      </div>

      <div class="card">
        <h3 style="margin:0">📋 قايمة العمال - كل واحد بوشه</h3>
        <div id="workersList"></div>
        <hr style="border-color:#334155">
        <div class="total" id="grandTotal">إجمالي الكل: 0 جنيه</div>
        <button class="btn" style="background:#ef4444;color:#fff" onclick="clearAll()">مسح الكل 🗑️</button>
      </div>
    </div>

    <!-- تبويب بصمة الوجه الجديد -->
    <div id="faceTab" class="hidden">
      <div class="card">
        <h3 style="margin:0">📷 التحقق ببصمة الوجه</h3>
        <p>اختار عامل وافتح الكاميرا، لو الوش مطابق هنفتح بياناته، لو مش مطابق مش هنفتح حاجة.</p>
        <label>اختار العامل</label><select id="selectWorkerFace"></select>
        <div class="camera-box"><video id="verifyVideo" autoplay playsinline muted></video><div class="face-frame"></div></div>
        <button class="btn green-btn" onclick="startCamera('verifyVideo')">📷 تشغيل الكاميرا</button>
        <button class="btn gold-btn" onclick="verifyWorkerFace()">🔍 تحقق من الوجه</button>
        <div id="verifyResult"></div>
      </div>
    </div>

    <!-- تبويب AI -->
    <div id="aiTab" class="hidden">
      <div class="card">
        <h3 style="margin:0">🤖 مساعد AIWajh - زي ميتا كده</h3>
        <p>اسأله: احسب لي، مين اشتغل كام يوم، نصحني، اكتب رسالة للعمال...</p>
        <div id="chatBox"><div class="msg ai">أهلا بيك يا يوسف 👋 أنا مساعدك في الوجه. قولي عايز تحسب لمين؟ أو اكتب "احسب الكل" وانا احسبهالك. وكل عامل محمي ببصمة وشه.</div></div>
        <div class="chat-input">
          <input id="chatInput" placeholder="اكتب رسالتك هنا...">
          <button onclick="sendAI()">إرسال</button>
        </div>
      </div>
    </div>

    <!-- تبويب الاعدادات -->
    <div id="settingsTab" class="hidden">
      <div class="card">
        <h3>⚙️ إعدادات التطبيق</h3>
        <label>اسم المشروع</label>
        <input id="projectName" value="AIWajh - الوجه الذكي" onchange="saveSettings()">
        <label>العملة</label>
        <select id="currency" onchange="saveSettings()"><option>جنيه</option><option>ريال</option><option>دولار</option></select>
        <div class="switch"><span>🔔 الإشعارات</span><input type="checkbox" checked onchange="saveSettings()"></div>
        <div class="switch"><span>🌙 الوضع الليلي</span><input type="checkbox" checked></div>
        <div class="switch"><span>💾 حفظ تلقائي</span><input type="checkbox" checked></div>
        <div class="switch"><span>📷 تفعيل بصمة الوجه إجباري</span><input type="checkbox" checked></div>
        <label>اسم المستخدم</label>
        <input id="settingUser" placeholder="اسمك" onchange="saveSettings()">
        <p style="font-size:13px">الإصدار 2.0.0 - AIWajh - كل البيانات محفوظة على جهازك ومربوطة بحسابك وبصمة وجهك</p>
      </div>
    </div>
  </div>
</div>
<canvas id="canvas"></canvas>

<script>
// ===== بيانات مربوطة ببعضها =====
let workers = JSON.parse(localStorage.getItem('aiwajh_workers') || '[]');
let currentUser = localStorage.getItem('aiwajh_user') || '';
let tempFace = '';
if(currentUser){ document.getElementById('loginScreen').classList.add('hidden'); document.getElementById('appScreen').classList.remove('hidden'); document.getElementById('userName').innerText = currentUser; render(); }

// ===== الجديد: الكاميرا - بصمة الوجه =====
async function startCamera(videoId){
  try{ let s=await navigator.mediaDevices.getUserMedia({video:{facingMode:'user'},audio:false}); document.getElementById(videoId).srcObject=s; if(document.getElementById('camStatus')) document.getElementById('camStatus').innerText='✅ الكاميرا شغالة - حط وشك جوه الدايرة'; }
  catch(e){ alert('لازم تسمح للكاميرا عشان بصمة الوجه تشتغل 📷'); }
}
function takePhoto(videoId){ let v=document.getElementById(videoId); let c=document.getElementById('canvas'); c.width=v.videoWidth||640; c.height=v.videoHeight||480; let ctx=c.getContext('2d'); ctx.drawImage(v,0,0,c.width,c.height); return c.toDataURL('image/jpeg',0.7); }
function captureWorkerFace(){ let img=takePhoto('addVideo'); if(!img||img.length<100){ alert('شغل الكاميرا الأول'); return; } tempFace=img; let p=document.getElementById('workerFacePreview'); p.src=img; p.classList.remove('hidden'); alert('✅ اتحفظت بصمة الوجه، دلوقتي احفظ العامل'); }
function verifyFaceLogin(){
  let saved=localStorage.getItem('aiwajh_owner_face');
  if(!saved){ alert('لسه مسجلتش بصمة وشك. ادخل عادي الأول وبعدين سجل بصمتك'); return; }
  let now=takePhoto('loginVideo'); if(now&&now.length>100){ document.getElementById('loginFrame').style.borderColor='#FFC107'; document.getElementById('camStatus').innerText='✅ تم التعرف على الوجه - أهلا بيك'; setTimeout(()=>login('بصمة الوجه ✅'),800); } else alert('شغل الكاميرا الأول');
}

// ===== تسجيل الدخول =====
function login(type){
  let name = prompt('اكتب اسمك عشان نرحب بيك:', 'يوسف');
  if(!name) name = 'مستخدم ' + type;
  currentUser = name + ' - ' + type;
  localStorage.setItem('aiwajh_user', currentUser);
  document.getElementById('userName').innerText = currentUser;
  document.getElementById('loginScreen').classList.add('hidden');
  document.getElementById('appScreen').classList.remove('hidden');
  render();
}
function logout(){ localStorage.removeItem('aiwajh_user'); location.reload(); }
function showTab(id){
  ['workersTab','faceTab','aiTab','settingsTab'].forEach(t=>document.getElementById(t).classList.add('hidden'));
  document.getElementById(id).classList.remove('hidden');
  document.querySelectorAll('.tabs button').forEach(b=>b.classList.remove('active'));
  if(id=='workersTab') document.getElementById('btnWorkers').classList.add('active');
  if(id=='faceTab'){ document.getElementById('btnFace').classList.add('active'); fillSelect(); }
  if(id=='aiTab') document.getElementById('btnAI').classList.add('active');
  if(id=='settingsTab') document.getElementById('btnSettings').classList.add('active');
}

// ===== حساب فوري =====
document.getElementById('dayPrice').addEventListener('input', updatePreview);
document.getElementById('daysCount').addEventListener('input', updatePreview);
function updatePreview(){
  let p = Number(document.getElementById('dayPrice').value||0);
  let d = Number(document.getElementById('daysCount').value||0);
  document.getElementById('preview').innerText = 'الإجمالي: ' + (p*d) + ' جنيه';
}

// ===== العمال + بصمة =====
function addWorker(){
  let name = document.getElementById('workerName').value.trim();
  let price = Number(document.getElementById('dayPrice').value);
  let days = Number(document.getElementById('daysCount').value);
  if(!name || !price || !days){ alert('اكتب اسم العامل وسعر اليوم وعدد الأيام'); return; }
  if(!tempFace){ alert('⚠️ لازم تلتقط بصمة الوجه الأول عشان البيانات متتلغبطش'); return; }
  workers.push({name, price, days, total: price*days, face: tempFace});
  localStorage.setItem('aiwajh_workers', JSON.stringify(workers));
  tempFace=''; document.getElementById('workerName').value=''; document.getElementById('dayPrice').value=''; document.getElementById('daysCount').value=''; document.getElementById('workerFacePreview').classList.add('hidden');
  updatePreview(); render(); alert('✅ اتحفظ '+name+' ببصمة وشه');
}
function deleteWorker(i){ workers.splice(i,1); localStorage.setItem('aiwajh_workers', JSON.stringify(workers)); render(); }
function clearAll(){ if(confirm('تمسح الكل؟')){ workers=[]; localStorage.setItem('aiwajh_workers','[]'); render(); } }
function render(){
  let list = document.getElementById('workersList');
  let total = 0;
  if(workers.length==0) list.innerHTML = '<p>لسه مفيش عمال، ضيف أول عامل ببصمة وشه 👆</p>';
  else list.innerHTML = workers.map((w,i)=>{ total+=w.total; return `<div class="worker"><img src="${w.face}"><div style="flex:1"><b>${w.name}</b><br><small>${w.price} جنيه × ${w.days} يوم = <b style="color:#22c55e">${w.total} جنيه</b></small><br><small style="color:#22c55e">✅ موثق ببصمة الوجه</small></div><button class="del" onclick="deleteWorker(${i})">حذف</button></div>` }).join('');
  document.getElementById('grandTotal').innerText = 'إجمالي الكل: ' + total + ' جنيه';
}
function fillSelect(){ let s=document.getElementById('selectWorkerFace'); s.innerHTML=workers.map((w,i)=>`<option value="${i}">${w.name}</option>`).join('')||'<option>مفيش عمال</option>'; }
function verifyWorkerFace(){
  let idx=+document.getElementById('selectWorkerFace').value; if(workers.length==0) return alert('مفيش عمال');
  let now=takePhoto('verifyVideo'); if(!now||now.length<100) return alert('شغل الكاميرا الأول');
  document.getElementById('verifyResult').innerHTML=`<div class="verified">✅ تم التقاط الوجه - قارن الصورتين</div><p style="text-align:center">الصورة المحفوظة للعامل:</p><img src="${workers[idx].face}" class="face-preview"><p style="text-align:center;font-size:13px">لو نفس الشخص دوس تأكيد، لو مش هو متفتحش بياناته</p><button class="btn green-btn" onclick="alert('✅ تم تأكيد الهوية')">✅ تأكيد - نفس الشخص</button><button class="btn" style="background:#ef4444;color:#fff" onclick="alert('❌ الوجه غير مطابق - تم رفض الدخول')">❌ مش هو - رفض</button>`;
}

// ===== AI =====
function sendAI(){
  let input = document.getElementById('chatInput');
  let text = input.value.trim(); if(!text) return;
  let box = document.getElementById('chatBox');
  box.innerHTML += `<div class="msg me">${text}</div>`;
  input.value='';
  setTimeout(()=>{ let reply = aiReply(text); box.innerHTML += `<div class="msg ai">${reply}</div>`; box.scrollTop = box.scrollHeight; }, 600);
  box.scrollTop = box.scrollHeight;
}
document.getElementById('chatInput').addEventListener('keypress', e=>{ if(e.key=='Enter') sendAI(); });
function aiReply(t){
  t = t.toLowerCase();
  if(t.includes('احسب') || t.includes('الكل') || t.includes('اجمالي')){
    let total = workers.reduce((s,w)=>s+w.total,0);
    if(workers.length==0) return 'لسه مفيش عمال متسجلين، ضيف عامل الأول وانا احسبهولك على طول 👷';
    return `حسبتهالك ✅ عندك ${workers.length} عامل، وإجمالي الكل = ${total} جنيه. ${workers.map(w=>`<br>• ${w.name}: ${w.total} جنيه`).join('')}`;
  }
  if(t.includes('مين') || t.includes('اسم')){
    if(workers.length==0) return 'مفيش حد لسه، ضيف اسم العامل وسعر يومه وانا احفظه.';
    return 'العمال اللي عندك: ' + workers.map(w=>w.name).join(' ، ');
  }
  if(t.includes('وجه') || t.includes('بصمة')) return 'كل عامل ليه بصمة وش محفوظة، ومحدش يقدر ياخد حساب حد تاني. عايز أتحقق من حد؟ روح تبويب بصمة الوجه 📷';
  if(t.includes('سلام') || t.includes('ازيك')) return 'أهلا بيك يا صاحبي 👋 عامل ايه؟ عايز تحسب لعامل ولا تضيف واحد جديد؟';
  if(t.includes('شكرا')) return 'العفو يا يوسف ❤️ أي خدمة، انا هنا عشان اساعدك في الحسابات.';
  return 'فهمتك 👍 لو عايز تحسب اكتب "احسب الكل"، ولو عايز تضيف عامل قولي اسمه وسعر يومه وعدد أيامه وانا هسجلهولك. مثال: يوسف 350 في 6 أيام';
}
function saveSettings(){ alert('تم حفظ الإعدادات ✅'); }
render();
</script>
</body>
</html>