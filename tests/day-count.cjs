const fs=require('fs'),vm=require('vm'),assert=require('assert');
const html=fs.readFileSync('app/src/main/assets/calculator.html','utf8'),c={};vm.createContext(c);vm.runInContext(html.split('<script>')[1].split('const ids=')[0],c);
const b={mode:'tin',principal:81000,months:3,tin:4.65,opening:.15,upfront:0,monthly:0};const near=(x,y,t=1e-9)=>assert(Math.abs(x-y)<t,`${x} != ${y}`);
near(c.computeLoan(b).apr,.05699465764427803);
for(const base of [350,360,365,366,364]){
 const d={...b,timing:'days',yearBase:base,periodDays:30};const r=c.computeLoan(d);let pv=0;for(let k=1;k<=3;k++)pv+=r.cash/Math.pow(1+r.apr,30*k/365);near(pv,80878.5,1e-6);
 const zero=c.computeLoan({...d,opening:0,months:1});near(zero.apr,Math.pow(1+.0465*30/base,365/30)-1);
}
assert(c.computeLoan({...b,timing:'days',yearBase:350,periodDays:30}).apr>c.computeLoan({...b,timing:'days',yearBase:360,periodDays:30}).apr);
const known={...b,mode:'payment',payment:28000,timing:'days',periodDays:30};near(c.computeLoan({...known,yearBase:350}).apr,c.computeLoan({...known,yearBase:366}).apr);
for(const change of [{yearBase:0},{yearBase:1001},{yearBase:365.5},{periodDays:0},{periodDays:367},{periodDays:30.5}])assert.throws(()=>c.computeLoan({...b,timing:'days',yearBase:365,periodDays:30,...change}));
console.log('PASS annual bases, monthly compatibility, independent discounted cash flow, known payments and validation');
