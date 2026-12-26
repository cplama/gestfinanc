const fs=require('fs'),vm=require('vm'),assert=require('assert');
const html=fs.readFileSync('app/src/main/assets/calculator.html','utf8'),c={};vm.createContext(c);vm.runInContext(html.split('<script>')[1].split('const ids=')[0],c);
assert.equal(c.schedule('2028-01-31',31,3).map(x=>x.days).join(), '29,31,30');
assert.equal(c.schedule('2027-01-10',15,2)[0].days,5);
assert.throws(()=>c.schedule('2027-01-10',32,2));
const d={startDate:'2027-01-31',dueDay:31,mode:'tin',principal:81000,months:3,tin:4.65,opening:.15,upfront:0,monthly:0,timing:'days',periodDays:28,yearBase:360};
const r=c.computeLoan(d);
let balance=d.principal,pv=0,t=0;
for(const n of [28,31,30]){balance=balance*(1+.0465*n/360)-r.payment;t+=n;pv+=r.cash/(1+r.apr)**(t/365);}
assert(Math.abs(balance)<1e-6&&Math.abs(pv-r.net)<1e-6);
assert.equal(c.computeLoan({...d,mode:'payment',payment:r.payment}).apr,r.apr);
console.log('Calendar OK');