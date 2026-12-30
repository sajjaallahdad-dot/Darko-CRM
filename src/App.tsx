import { useEffect, useState, type FormEvent, type ReactNode } from 'react';
import { Activity, Bell, CalendarDays, CheckCircle2, ChevronDown, Coffee, Download, LayoutDashboard, LogOut, Menu, Plus, Search, Settings, ShoppingBag, Target, Users, Upload, X } from 'lucide-react';
import { isSupabaseConfigured, supabase } from './lib/supabase';

type Customer = { id:string; customer_code?:string|null; name:string; customer_type:'home'|'supermarket'|'cafe'; phone?:string|null; city?:string|null; status:string };
const demo:Customer[] = [
{id:'1',customer_code:'DAR-000286',name:'کافه رُستا',customer_type:'cafe',phone:'0912 345 6789',city:'تهران',status:'active'},
{id:'2',customer_code:'DAR-000285',name:'سوپرمارکت هایپریوم',customer_type:'supermarket',phone:'0912 222 3344',city:'دماوند',status:'prospect'},
{id:'3',customer_code:'DAR-000284',name:'آرمان رضایی',customer_type:'home',phone:'0935 111 2233',city:'گیلاوند',status:'active'},
{id:'4',customer_code:'DAR-000283',name:'کافه کادر',customer_type:'cafe',phone:'0910 555 6677',city:'تهران',status:'inactive'}
];
const typeName=(v:string)=>v==='cafe'?'کافه':v==='supermarket'?'سوپرمارکت':'خانگی';
const statusName=(v:string)=>v==='active'?'فعال':v==='prospect'?'در مذاکره':v==='inactive'?'غیرفعال':'سرنخ';

export default function App(){
 const [customers,setCustomers]=useState<Customer[]>(demo),[user,setUser]=useState<any>(null),[page,setPage]=useState('dashboard'),[query,setQuery]=useState(''),[modal,setModal]=useState(false),[name,setName]=useState(''),[phone,setPhone]=useState(''),[kind,setKind]=useState<'home'|'supermarket'|'cafe'>('cafe'),[city,setCity]=useState(''),[email,setEmail]=useState(''),[password,setPassword]=useState(''),[fullName,setFullName]=useState(''),[authMode,setAuthMode]=useState<'login'|'signup'>('login'),[error,setError]=useState(''),[importMessage,setImportMessage]=useState('');
 useEffect(()=>{if(!supabase)return;supabase.auth.getSession().then(({data})=>setUser(data.session?.user||null));const {data:{subscription}}=supabase.auth.onAuthStateChange((_e,s)=>setUser(s?.user||null));return()=>subscription.unsubscribe();},[]);
 useEffect(()=>{if(!supabase||!user)return;supabase.from('customers').select('id,customer_code,name,customer_type,phone,city,status').order('created_at',{ascending:false}).then(({data})=>{if(data)setCustomers(data as Customer[])});},[user]);
 const filtered=customers.filter(c=>(c.name+' '+(c.phone||'')+' '+(c.customer_code||'')).toLowerCase().includes(query.toLowerCase()));
 async function login(e:FormEvent){e.preventDefault();setError('');if(authMode==='signup'){const {error}=await supabase!.auth.signUp({email,password,options:{data:{full_name:fullName}}});if(error)setError('ساخت حساب ناموفق بود: '+error.message);else setError('حساب ایجاد شد. اگر تأیید ایمیل فعال باشد، ایمیل خود را بررسی کن. نقش اولیه حساب کارشناس فروش است و مدیر سیستم باید سطح دسترسی مدیر را فعال کند.');return;}const {error}=await supabase!.auth.signInWithPassword({email,password});if(error)setError('ورود ناموفق بود. اطلاعات را بررسی کن.');}
 async function add(e:FormEvent){e.preventDefault();const row={name,phone:phone||null,type:kind==='supermarket'?'supermarket':'cafe',customer_type:kind,city:city||null,status:'lead'};if(supabase&&user){const {data,error}=await supabase.from('customers').insert(row).select().single();if(error){setError(error.message);return;}setCustomers([data as Customer,...customers]);}else setCustomers([{...row,id:crypto.randomUUID()},...customers]);setModal(false);setName('');setPhone('');setCity('');}
 
async function importCsv(file:File){
 setImportMessage('در حال بررسی فایل...');
 const text=await file.text();
 const lines=text.replace(/^\\uFEFF/,'').split(/\\r?\\n/).filter(line=>line.trim());
 if(lines.length<2){setImportMessage('فایل خالی است یا فقط عنوان ستون‌ها را دارد.');return;}
 const delimiter=(lines[0].match(/;/g)||[]).length>(lines[0].match(/,/g)||[]).length?';':',';
 const headers=parseCsvRow(lines[0],delimiter).map(v=>v.trim().toLowerCase());
 const find=(names:string[])=>headers.findIndex(h=>names.includes(h));
 const ni=find(['name','customer','business','نام','نام مشتری','نام کسب و کار','نام کسب‌وکار']);
 const pi=find(['phone','mobile','telephone','شماره تماس','تلفن','موبایل','شماره']);
 const ti=find(['customer_type','type','نوع','نوع مشتری','گروه مشتری']);
 const ci=find(['city','شهر','موقعیت']);
 const si=find(['status','وضعیت']);
 if(ni<0){setImportMessage('ستون نام مشتری پیدا نشد. عنوان ستون باید name یا نام مشتری باشد.');return;}
 const normalize=(v:string)=>v.replace(/[\\s\\-()+]/g,'').replace(/[۰-۹]/g,d=>String('۰۱۲۳۴۵۶۷۸۹'.indexOf(d))).replace(/[٠-٩]/g,d=>String('٠١٢٣٤٥٦٧٨٩'.indexOf(d)));
 const seen=new Set(customers.map(c=>normalize(c.phone||'')).filter(Boolean));
 const rows:any[]=[];let skipped=0;
 for(const line of lines.slice(1)){
  const cols=parseCsvRow(line,delimiter);const n=(cols[ni]||'').trim();if(!n)continue;
  const p=pi>=0?(cols[pi]||'').trim():'';const np=normalize(p);
  if(np&&seen.has(np)){skipped++;continue;}if(np)seen.add(np);
  const rawType=ti>=0?(cols[ti]||'').trim().toLowerCase():'';
  const customerType=(rawType.includes('super')||rawType.includes('سوپر'))?'supermarket':(rawType.includes('home')||rawType.includes('خانگی'))?'home':'cafe';
  const rawStatus=si>=0?(cols[si]||'').trim().toLowerCase():'';
  const status=rawStatus.includes('active')||rawStatus.includes('فعال')?'active':rawStatus.includes('inactive')||rawStatus.includes('غیرفعال')?'inactive':rawStatus.includes('prospect')||rawStatus.includes('مذاکره')?'prospect':'lead';
  rows.push({name:n,phone:p||null,type:customerType==='supermarket'?'supermarket':'cafe',customer_type:customerType,city:ci>=0?(cols[ci]||'').trim()||null:null,status});
 }
 if(!rows.length){setImportMessage('رکورد قابل واردسازی پیدا نشد.');return;}
 if(supabase&&user){
  const inserted:Customer[]=[];
  for(let i=0;i<rows.length;i+=100){const {data,error}=await supabase.from('customers').insert(rows.slice(i,i+100)).select('id,customer_code,name,customer_type,phone,city,status');if(error){setImportMessage('خطا در ورود اطلاعات: '+error.message);return;}inserted.push(...(data as Customer[]));}
  setCustomers(prev=>[...inserted,...prev]);
 }else setCustomers(prev=>[...rows.map((r,i)=>({...r,id:crypto.randomUUID(),customer_code:'DAR-'+String(287+i).padStart(6,'0')})),...prev]);
 setImportMessage(rows.length+' مشتری وارد شد؛ '+skipped+' شماره تکراری رد شد.');
}

if(isSupabaseConfigured&&!user)return <div className="login"><form onSubmit={login}><div className="logo">D<span>.</span></div><small>DARCO / CUSTOMER SYSTEM</small><h1>{authMode==='login'?'ورود به دارکو CRM':'ساخت حساب کاربری'}</h1><p>{authMode==='login'?'برای ورود از حساب کاربری سازمانی استفاده کن.':'حساب کاربری خود را ایجاد کن. نقش اولیه حساب کارشناس فروش خواهد بود.'}</p>{authMode==='signup'&&<label>نام و نام خانوادگی<input value={fullName} onChange={e=>setFullName(e.target.value)} required/></label>}<label>ایمیل<input type="email" value={email} onChange={e=>setEmail(e.target.value)} required/></label><label>رمز عبور<input type="password" value={password} onChange={e=>setPassword(e.target.value)} required/></label>{error&&<p className="error">{error}</p>}<button className="primary">{authMode==='login'?'ورود به سیستم':'ایجاد حساب'}</button><button type="button" className="auth-switch" onClick={()=>{setAuthMode(authMode==='login'?'signup':'login');setError('');}}>{authMode==='login'?'حساب نداری؟ ثبت‌نام کن':'حساب داری؟ وارد شو'}</button></form></div>;
 const menu=[['dashboard','نمای کلی',LayoutDashboard],['customers','مشتریان',Users],['pipeline','فرصت‌های فروش',Target],['tasks','پیگیری‌ها',CalendarDays],['orders','سفارش‌ها',ShoppingBag],['campaigns','کمپین‌ها',Activity]] as const;
 return <div className="app" dir="rtl"><aside><div className="brand"><div className="logo">D<span>.</span></div><div><b>DARCO</b><small>CRM SYSTEM</small></div></div><div className="workspace"><Coffee size={18}/><span>دارکو رستری</span><ChevronDown size={14}/></div><small className="section">WORKSPACE</small>{menu.map(([id,label,Icon]:any)=><button className={'nav '+(page===id?'active':'')} onClick={()=>setPage(id)}><Icon size={18}/>{label}</button>)}<div className="bottom"><button className="nav"><Settings size={18}/>تنظیمات</button><div className="profile"><div className="avatar">D</div><div><b>{user?.email||'نسخه نمایشی'}</b><small>{user?'کاربر واردشده':'پیش‌نمایش'}</small></div>{user&&<button onClick={()=>supabase?.auth.signOut()}><LogOut size={15}/></button>}</div></div></aside>
 <main><header><button className="mobile"><Menu/></button><span>دارکو <b>/</b> {menu.find(m=>m[0]===page)?.[1]}</span><div><span className="date">{new Intl.DateTimeFormat('fa-IR',{weekday:'long',day:'numeric',month:'long'}).format(new Date())}</span><button className="bell"><Bell size={18}/></button></div></header><section className="content"><div className="heading"><div><small>DARCO / CUSTOMER RELATIONSHIP MANAGEMENT</small><h1>{menu.find(m=>m[0]===page)?.[1]}</h1><p>تصویر عملیاتی مشتریان، فروش و پیگیری‌های دارکو.</p></div><button className="primary" onClick={()=>setModal(true)}><Plus size={17}/> مشتری جدید</button></div>{!isSupabaseConfigured&&<div className="banner">محیط نمایشی فعال است. پس از اتصال دیتابیس، اطلاعات واقعی ذخیره می‌شوند.</div>}
 {page==='dashboard'&&<><div className="stats"><Stat icon={<Users/>} title="کل مشتریان" value={String(customers.length)} note="بانک اطلاعات مشتریان"/><Stat icon={<Target/>} title="سرنخ‌های فروش" value={String(customers.filter(c=>c.status==='lead'||c.status==='prospect').length)} note="نیازمند پیگیری"/><Stat icon={<CheckCircle2/>} title="مشتریان فعال" value={String(customers.filter(c=>c.status==='active').length)} note="دارای ارتباط فعال"/><Stat icon={<CalendarDays/>} title="پیگیری‌های امروز" value="۴" note="۳ مورد در انتظار"/></div><div className="grid"><div className="panel"><div className="panel-title"><div><h2>وضعیت مشتریان</h2><p>ترکیب وضعیت بانک اطلاعاتی</p></div><Target/></div>{[['سرنخ جدید','lead'],['در حال مذاکره','prospect'],['مشتری فعال','active'],['غیرفعال','inactive']].map(([label,status])=><div className="barrow"><div><span>{label}</span><b>{customers.filter(c=>c.status===status).length}</b></div><i><em style={{width:(customers.filter(c=>c.status===status).length/Math.max(customers.length,1)*100)+'%'}}/></i></div>)}</div><div className="panel"><div className="panel-title"><div><h2>پیگیری‌های پیش‌رو</h2><p>اقداماتی که نباید فراموش شوند</p></div><CalendarDays/></div>{['تماس با کافه‌های در حال مذاکره','پیگیری سفارش مشتریان قدیمی','بررسی سرنخ‌های کمپین اخیر','تماس مجدد با سوپرمارکت‌ها'].map((t,i)=><div className="task"><CheckCircle2 size={17}/><div><b>{t}</b><small>{i<2?'امروز':'فردا'} · تیم فروش</small></div></div>)}</div></div></>}
 {page==='customers'&&<div className="panel"><div className="panel-title"><div><h2>بانک مشتریان</h2><p>مدیریت و دسته‌بندی ارتباطات دارکو</p></div><div className="table-actions"><label className="import"><Upload size={15}/> ورود CSV<input type="file" accept=".csv,text/csv" onChange={e=>{const file=e.target.files?.[0];if(file)void importCsv(file);e.currentTarget.value='';}}/></label><button className="export" onClick={()=>{const csv='نام,نوع,شماره,شهر,وضعیت\n'+filtered.map(c=>[c.name,typeName(c.customer_type),c.phone||'',c.city||'',statusName(c.status)].join(',')).join('\n');const a=document.createElement('a');a.href=URL.createObjectURL(new Blob(['\uFEFF'+csv],{type:'text/csv'}));a.download='darco-customers.csv';a.click();}}><Download size={15}/> خروجی CSV</button></div></div>{importMessage&&<div className="import-message">{importMessage}</div>}<div className="search"><Search size={17}/><input placeholder="جست‌وجو نام، شماره یا کد مشتری..." value={query} onChange={e=>setQuery(e.target.value)}/></div><div className="tablewrap"><table><thead><tr><th>مشتری</th><th>کد</th><th>گروه</th><th>شهر</th><th>وضعیت</th><th>شماره تماس</th></tr></thead><tbody>{filtered.map(c=><tr><td><b>{c.name}</b></td><td>{c.customer_code||'—'}</td><td>{typeName(c.customer_type)}</td><td>{c.city||'—'}</td><td><span className={'pill '+c.status}>{statusName(c.status)}</span></td><td dir="ltr">{c.phone||'—'}</td></tr>)}</tbody></table>{filtered.length===0&&<p className="empty">مشتری‌ای پیدا نشد.</p>}</div></div>}
 {page!=='dashboard'&&page!=='customers'&&<div className="panel coming"><div className="coming-icon"><ShoppingBag size={25}/></div><h2>این ماژول در حال توسعه است</h2><p>در نقشه راه DARCO CRM قرار دارد و در فاز بعدی فعال می‌شود.</p></div>}
 <footer>DARCO CRM · نسخه ۰.۱ <span>ساخته‌شده برای دارکو</span></footer></section></main>
 {modal&&<div className="overlay"><form className="dialog" onSubmit={add}><div className="dialoghead"><h2>ثبت مشتری جدید</h2><button type="button" onClick={()=>setModal(false)}><X/></button></div><label>نام مشتری<input value={name} onChange={e=>setName(e.target.value)} required placeholder="نام شخص یا کسب‌وکار"/></label><label>شماره تماس<input value={phone} onChange={e=>setPhone(e.target.value)} placeholder="09..."/></label><label>نوع مشتری<select value={kind} onChange={e=>setKind(e.target.value as any)}><option value="cafe">کافه</option><option value="supermarket">سوپرمارکت</option><option value="home">خانگی</option></select></label><label>شهر<input value={city} onChange={e=>setCity(e.target.value)} placeholder="تهران"/></label><div className="dialogactions"><button type="button" onClick={()=>setModal(false)}>انصراف</button><button className="primary">ثبت مشتری</button></div></form></div>}</div>;
}
function Stat({icon,title,value,note}:{icon:ReactNode,title:string,value:string,note:string}){return <div className="stat"><div className="stat-icon">{icon}</div><small>{title}</small><strong>{value}</strong><p>{note}</p></div>}

function parseCsvRow(line:string,delimiter:string){const out:string[]=[];let value='';let quoted=false;for(let i=0;i<line.length;i++){const ch=line[i];if(ch==='"'&&quoted&&line[i+1]==='"'){value+='"';i++;}else if(ch==='"'){quoted=!quoted;}else if(ch===delimiter&&!quoted){out.push(value);value='';}else value+=ch;}out.push(value);return out;}
