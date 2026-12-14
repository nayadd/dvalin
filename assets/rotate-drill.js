// Rotate drill: given A, the carry flag and RLCA/RRCA/RLA/RRA, what are A and C afterwards? Usage: <div data-rotate-drill></div>
(function(){
  const bin=n=>n.toString(2).padStart(8,'0').replace(/(....)/,'$1 ');
  const rnd=n=>Math.floor(Math.random()*n);
  const OPS={
    RLCA:(a,c)=>[((a<<1)|(a>>7))&255,a>>7],
    RRCA:(a,c)=>[((a>>1)|(a<<7))&255,a&1],
    RLA:(a,c)=>[((a<<1)|c)&255,a>>7],
    RRA:(a,c)=>[(a>>1)|(c<<7),a&1]};
  const NAMES=Object.keys(OPS);
  function mount(el){
    const mk=t=>document.createElement(t);
    const prompt=mk('p'), form=mk('p'), out=mk('p'), tally=mk('p'), btn=mk('button'), a=mk('input'), lab=mk('label'), c=mk('input');
    out.setAttribute('aria-live','polite'); tally.className='quiz-score'; btn.style.font=a.style.font='inherit';
    a.size=10; a.setAttribute('aria-label','A afterwards, in binary'); c.type='checkbox'; lab.append(c,' C on');
    form.append('A = ',a,' ',lab,' ',btn); el.append(prompt,form,out,tally);
    let av,cv,op,solved,tried,right=0,seen=0;
    function next(){
      av=rnd(256); cv=rnd(2); op=NAMES[rnd(4)]; solved=tried=false;
      a.value=''; c.checked=false; out.textContent=''; btn.textContent='Check';
      prompt.innerHTML=`A = <code>${bin(av)}</code>, C = ${cv}. What are A and C after <strong>${op}</strong>?`;
    }
    function check(){
      if(solved) return next();
      const s=a.value.replace(/\s/g,'');
      if(!/^[01]{8}$/.test(s)){ out.textContent='Type A as 8 binary digits, like 0000 0011.'; return; }
      const [wa,wc]=OPS[op](av,cv), ga=parseInt(s,2), okA=ga===wa, okC=+c.checked===wc;
      if(!tried){ seen++; if(okA&&okC) right++; tried=true; }
      tally.textContent=`First-try: ${right} / ${seen}`;
      const through=op.length===3;
      if(okA&&okC){ solved=true; btn.textContent='Next'; out.textContent=`Correct. The bit that fell off the ${op[1]==='L'?'left':'right'} went into C.`; }
      else if(!okA) out.textContent=`Not yet: check A. ${op[1]==='L'?'Every bit moves one place left.':'Every bit moves one place right.'} ${through?'The empty end gets the old C.':'The bit that falls off wraps round to the other end.'}`;
      else out.textContent=`Not yet: check C. It gets the bit that fell off the ${op[1]==='L'?'left':'right'} end of the old A.`;
    }
    btn.onclick=check; a.onkeydown=e=>{ if(e.key==='Enter') check(); };
    next();
  }
  document.addEventListener('DOMContentLoaded',()=>document.querySelectorAll('[data-rotate-drill]').forEach(mount));
})();
