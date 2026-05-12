// FULL DASHBOARD (connected via login, with role-based entry)
function openFullDashboard(role) {
  const dashboardHTML = `<!DOCTYPE html>
  <html lang="en">
  <head><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1.0"><title>Secure Gate | ${role.toUpperCase()} Dashboard</title><link href="https://fonts.googleapis.com/css2?family=Poppins:wght@300;400;500;600;700;800&display=swap" rel="stylesheet"><link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.0.0-beta3/css/all.min.css"><style>
    *{margin:0;padding:0;box-sizing:border-box;font-family:'Poppins',sans-serif;}body{background:#0B0F1C;color:#EFF3FC;}.app-wrapper{display:flex;}.sidebar{width:270px;background:#0F1424;border-right:1px solid #2A2F4A;height:100vh;position:sticky;top:0;padding-top:28px;}.sidebar-header{padding:0 24px 20px;}.sidebar-header h2{background:linear-gradient(135deg,#A0E9FF,#4F9EFF);-webkit-background-clip:text;background-clip:text;color:transparent;}.nav-item{padding:12px 24px;margin:6px 12px;border-radius:24px;display:flex;gap:14px;cursor:pointer;transition:0.2s;color:#AAB5D0;}.nav-item.active{background:#1E2A48;color:white;}.main-content{flex:1;padding:28px 32px;}.cards-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:24px;margin-bottom:32px;}.stat-card{background:#101524;border-radius:28px;padding:20px;border:1px solid #1F2742;}.section-card{background:#101524;border-radius:28px;padding:24px;margin-bottom:28px;}.role-switch{display:flex;gap:12px;margin:28px 20px;}.role-badge{background:#1A1F2E;padding:8px 14px;border-radius:40px;text-align:center;font-size:0.8rem;display:inline-block;margin-bottom:20px;}.hidden-section{display:none;}input,select{background:#1B1F30;border:1px solid #2A2F44;border-radius:20px;padding:12px;color:white;width:100%;margin-bottom:12px;}button{background:#2D3A5E;border:none;padding:10px 18px;border-radius:40px;color:white;cursor:pointer;}.primary{background:#4F9EFF;}.locker-grid{display:flex;gap:16px;flex-wrap:wrap;margin-top:16px;}.locker{padding:14px;background:#1F253E;border-radius:24px;width:100px;text-align:center;cursor:pointer;transition:0.2s;}.alert-item{background:rgba(220,70,70,0.12);border-left:4px solid #ff5e6e;padding:14px;border-radius:18px;margin-bottom:12px;}table{width:100%;border-collapse:collapse;}th,td{padding:12px 6px;border-bottom:1px solid #1F253E;text-align:left;}.search-box input{width:260px;margin-bottom:20px;}@media (max-width:800px){.sidebar{width:80px;}.nav-item span{display:none;}}</style></head>
  <body><div class="app-wrapper"><aside class="sidebar"><div class="sidebar-header"><h2><i class="fas fa-shield-alt"></i> Secure Gate</h2></div><div class="nav-item active" data-section="dashboard"><i class="fas fa-tachometer-alt"></i><span>Dashboard</span></div><div class="nav-item" data-section="visitor-entry"><i class="fas fa-user-plus"></i><span>Entry</span></div><div class="nav-item" data-section="logbook"><i class="fas fa-history"></i><span>Logbook</span></div><div class="nav-item" data-section="alerts"><i class="fas fa-exclamation-triangle"></i><span>Alerts</span></div><div class="nav-item" data-section="lockers"><i class="fas fa-box"></i><span>Lockers</span></div><div style="margin:20px"><div class="role-badge"><i class="fas fa-user-tag"></i> Logged in as: <strong>${role.toUpperCase()}</strong></div></div></aside><main class="main-content"><div id="dashboard-section"><div class="cards-grid" id="summaryCards"></div></div><div id="visitor-entry-section" class="hidden-section"><div class="section-card"><h3>📝 Register Visitor</h3><input type="text" id="visName" placeholder="Full Name"><input type="text" id="visPhone" placeholder="Phone Number"><input type="text" id="visFlat" placeholder="Flat No"><input type="text" id="visPurpose" placeholder="Purpose"><button id="addVisitorBtn" class="primary">Grant Entry</button></div></div><div id="logbook-section" class="hidden-section"><div class="section-card"><div class="search-box"><input type="text" id="searchLogInput" placeholder="🔍 Search name, flat, phone"></div><table><thead><tr><th>Name</th><th>Phone</th><th>Flat</th><th>Entry</th><th>Exit</th><th>Status</th></tr></thead><tbody id="logTableBody"></tbody></table></div></div><div id="alerts-section" class="hidden-section"><div id="alertsList"></div></div><div id="lockers-section" class="hidden-section"><div class="section-card"><div class="locker-grid" id="lockerGrid"></div><p style="margin-top:12px;font-size:0.7rem;">Click available locker to assign delivery</p></div></div></main></div><script>
      let visitors = []; 
      let currentRole = "${role}"; 
      let lockers = [{id:1,status:"available"},{id:2,status:"available"},{id:3,status:"available"},{id:4,status:"available"}];
      
      async function loadVisitors() {
        try {
          const res = await fetch('http://127.0.0.1:5000/api/visitors', { credentials: 'include' });
          const data = await res.json();
          if (data.success) {
            visitors = data.visitors.map(v => ({
              id: v.id,
              name: v.name,
              phone: v.phone,
              flat: v.flat,
              purpose: v.purpose || '',
              entryTime: v.entry_time,
              leftFlatTime: v.left_flat_time,
              exitTime: v.exit_time,
              status: v.status || 'active',
              otp: v.otp
            }));
          }
        } catch (e) {
          console.error('Load visitors error:', e);
        }
        renderAll();
      }
      
      function getAlerts(){let phoneMap=new Map();visitors.forEach(v=>{if(v.phone){if(!phoneMap.has(v.phone))phoneMap.set(v.phone,new Set());phoneMap.get(v.phone).add(v.flat)}});let alerts=[];for(let[phone,flats] of phoneMap)if(flats.size>1)alerts.push(\`⚠️ Suspicious: \${phone} used across flats: \${[...flats].join(", ")}\`);visitors.forEach(v=>{if(visitors.filter(x=>x.phone===v.phone).length>=2 && !alerts.some(a=>a.includes(v.phone)))alerts.push(\`🔄 Repeated visits from \${v.phone}\`);});return alerts;}
      
      function renderAll(){let activeCount=visitors.filter(v=>v.status==="active").length;let totalToday=visitors.filter(v=>new Date(v.entryTime).toDateString()===new Date().toDateString()).length;let alertCount=getAlerts().length;document.getElementById("summaryCards").innerHTML=\`<div class="stat-card"><div>Today's Visitors</div><div style="font-size:2rem;">\${totalToday}</div></div><div class="stat-card"><div>Active Inside</div><div style="font-size:2rem;">\${activeCount}</div></div><div class="stat-card"><div>Alerts</div><div style="font-size:2rem;">\${alertCount}</div></div>\`; let tbody=document.getElementById("logTableBody");if(tbody){let searchTerm=(document.getElementById("searchLogInput")?.value||"").toLowerCase();let filtered=visitors.filter(v=>v.name.toLowerCase().includes(searchTerm)||v.flat.includes(searchTerm)||v.phone.includes(searchTerm));tbody.innerHTML=filtered.map(v=>\`<tr><td>\${v.name}</td><td>\${v.phone}</td><td>\${v.flat}</td><td>\${new Date(v.entryTime).toLocaleTimeString()}</td><td>\${v.exitTime?new Date(v.exitTime).toLocaleTimeString():"—"}</td><td>\${v.status==="active"?"🟢 Inside":"🔴 Exited"}</td></tr>\`).join("");}document.getElementById("alertsList").innerHTML=getAlerts().length?getAlerts().map(a=>\`<div class="alert-item"><i class="fas fa-bell"></i> \${a}</div>\`).join(""):"<div class='alert-item' style='border-left-color:#2ecc71'>✅ No suspicious activity</div>";document.getElementById("lockerGrid").innerHTML=lockers.map(l=>\`<div class="locker" style="background:\${l.status==='available'?'#1F3A3F':'#442E38'}" data-id="\${l.id}"><i class="fas fa-\${l.status==='available'?'unlock':'lock'}"></i><br/>Locker \${l.id}<br/>\${l.status}</div>\`).join("");document.querySelectorAll(".locker").forEach(div=>{if(div.innerText.includes("available"))div.addEventListener("click",()=>{let id=parseInt(div.getAttribute("data-id"));let locker=lockers.find(l=>l.id===id);if(locker&&locker.status==="available"&&(currentRole==="guard"||currentRole==="admin")){locker.status="occupied";renderAll();alert("Locker assigned for delivery");}});});}
      
      document.getElementById("addVisitorBtn")?.addEventListener("click", async () => {
        if (currentRole === "resident") {
          alert("Residents cannot add visitors");
          return;
        }
        let name = document.getElementById("visName").value,
            phone = document.getElementById("visPhone").value,
            flat = document.getElementById("visFlat").value,
            purpose = document.getElementById("visPurpose").value;
        if (!name || !phone || !flat || !purpose) return alert("Fill all fields");
        
        try {
          const res = await fetch('http://127.0.0.1:5000/api/visitors', {
            method: 'POST',
            credentials: 'include',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ name, phone, flat, purpose })
          });
          const data = await res.json();
          if (data.success) {
            alert("Visitor added! OTP: " + data.otp);
            loadVisitors();
            document.getElementById("visName").value = "";
            document.getElementById("visPhone").value = "";
            document.getElementById("visFlat").value = "";
            document.getElementById("visPurpose").value = "";
          } else {
            alert("Error: " + data.message);
          }
        } catch (e) {
          console.error('Add visitor error:', e);
          alert("Failed to add visitor");
        }
      });
      
      document.querySelectorAll(".nav-item").forEach(nav=>nav.addEventListener("click",()=>{document.querySelectorAll("[id\$='-section']").forEach(el=>el.classList.add("hidden-section"));document.getElementById(\`\${nav.getAttribute("data-section")}-section\`).classList.remove("hidden-section");document.querySelectorAll(".nav-item").forEach(n=>n.classList.remove("active"));nav.classList.add("active");}));
      document.getElementById("searchLogInput")?.addEventListener("input",()=>renderAll());
      if(currentRole==="resident"){document.getElementById("addVisitorBtn")?.setAttribute("disabled","disabled");}
      
      loadVisitors();
      document.getElementById("visitor-entry-section").classList.add("hidden-section");
      document.getElementById("logbook-section").classList.add("hidden-section");
      document.getElementById("alerts-section").classList.add("hidden-section");
      document.getElementById("lockers-section").classList.add("hidden-section");
    <\/script><\/body><\/html>`;
  const win = window.open();
  win.document.write(dashboardHTML);
  win.document.close();
}

// Login Modal Logic
const modal = document.getElementById('loginModal');
const showBtn = document.getElementById('showLoginBtn');
const closeBtn = document.getElementById('closeLoginBtn');
const roleOptions = document.querySelectorAll('.role-option');

function openModal() {
  modal.classList.add('active');
}

function closeModal() {
  modal.classList.remove('active');
}

showBtn.addEventListener('click', openModal);
closeBtn.addEventListener('click', closeModal);

roleOptions.forEach(option => {
  option.addEventListener('click', (e) => {
    const role = option.getAttribute('data-role');
    closeModal();
    openFullDashboard(role);
  });
});

// Close on backdrop click
modal.addEventListener('click', (e) => {
  if (e.target === modal) closeModal();
});