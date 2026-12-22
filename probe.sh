#!/bin/sh
M=VJ7C
echo "== $M $(date -u)"
echo "HOST=$(hostname) UID=$(id -u)"
echo "-- pods"; grep -o 'pods/[0-9a-f-]*' /proc/self/mountinfo 2>/dev/null | sort -u | head -3
echo "-- cachens"; grep -o 'cachemounts/[^ ,]*' /proc/self/mountinfo 2>/dev/null | head -5
echo "-- route"; cat /proc/net/route 2>/dev/null | head -8
echo "-- arp-before"; cat /proc/net/arp 2>/dev/null
node - <<'EOJ'
const net=require('net');
const t=(host,port,ms=2500)=>new Promise(r=>{const s=new net.Socket();const t0=Date.now();
 s.setTimeout(ms);s.once('connect',()=>{s.destroy();r(`OPEN ${Date.now()-t0}ms`)});
 s.once('timeout',()=>{s.destroy();r('TIMEOUT')});s.once('error',e=>{s.destroy();r(e.code)});
 s.connect(port,host)});
(async()=>{
 const gwPorts=[22,80,443,1234,2375,2376,3000,5000,6443,8080,8443,9090,10250,10255,9100];
 console.log('-- gateway 10.66.0.1 ports');
 for(const p of gwPorts){console.log(`10.66.0.1:${p} ${await t('10.66.0.1',p)}`)}
 console.log('-- neighbours 10.66.0.0/24 (port 1234 probe for host discovery)');
 const hosts=[];for(let i=2;i<=40;i++)hosts.push('10.66.0.'+i);
 const res=await Promise.all(hosts.map(async h=>`${h} ${await t(h,1234,2000)}`));
 console.log(res.filter(x=>!/TIMEOUT|EHOSTUNREACH/.test(x)).join('\n')||'(all unreachable)');
 console.log('-- summary neighbours: '+res.filter(x=>!/TIMEOUT|EHOSTUNREACH/.test(x)).length+' responded of '+hosts.length);
 console.log('-- misc');
 for(const [h,p] of [['169.254.169.254',80],['10.96.0.10',53],['10.96.0.1',443],['127.0.0.1',1234]]){
   console.log(`${h}:${p} ${await t(h,p)}`)}
})();
EOJ
echo "-- arp-after"; cat /proc/net/arp 2>/dev/null
echo "-- http 10.66.0.1:1234"
curl -sS -m 6 -o /tmp/g1 -w 'rc_code=%{http_code} t=%{time_total} sz=%{size_download}\n' http://10.66.0.1:1234/ 2>&1 | head -3
head -c 200 /tmp/g1 2>/dev/null | od -c 2>/dev/null | head -6
echo "== $M done"
