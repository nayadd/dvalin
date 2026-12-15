// BIT/RES/SET decoding drill: given the byte after CB (40-FF), name the operation, the bit and the register. Usage: <div data-bit-drill></div>
(function(){
  const R8=['B','C','D','E','H','L','[HL]','A'], OPS=['BIT','RES','SET'];
  const hex=n=>n.toString(16).toUpperCase().padStart(2,'0'), bin=n=>n.toString(2).padStart(8,'0');
  function mount(el){
    const mk=t=>document.createElement(t);
    const prompt=mk('p'), form=mk('p'), out=mk('p'), tally=mk('p'), op=mk('select'), bit=mk('select'), reg=mk('select'), btn=mk('button');
    out.setAttribute('aria-live','polite'); tally.className='quiz-score';
    [op,bit,reg,btn].forEach(x=>x.style.font='inherit');
    op.setAttribute('aria-label','Operation'); bit.setAttribute('aria-label','Bit number'); reg.setAttribute('aria-label','Register');
    OPS.forEach(o=>op.add(new Option(o))); for(let i=0;i<8;i++) bit.add(new Option(String(i))); R8.forEach(r=>reg.add(new Option(r)));
    form.append(op,' ',bit,', ',reg,' ',btn); el.append(prompt,form,out,tally);
    let b,solved,tried,right=0,seen=0;
    function next(){
      b=0x40+Math.floor(Math.random()*192); solved=tried=false; out.textContent=''; btn.textContent='Check';
      prompt.innerHTML=`<code>CB ${hex(b)}</code>: what does it do?`;
    }
    function check(){
      if(solved) return next();
      const wo=(b>>6)-1, wb=(b>>3)&7, wr=b&7, s=bin(b), split=`${s.slice(0,2)} ${s.slice(2,5)} ${s.slice(5)}`;
      const ok=[op.selectedIndex===wo,bit.selectedIndex===wb,reg.selectedIndex===wr], names=['operation','bit','register'];
      if(!tried){ seen++; if(ok.every(x=>x)) right++; tried=true; }
      tally.textContent=`First-try: ${right} / ${seen}`;
      if(ok.every(x=>x)){ solved=true; btn.textContent='Next'; out.textContent=`Correct: ${OPS[wo]} ${wb}, ${R8[wr]}. ${split}.`; }
      else out.textContent=`Not yet: check the ${names.filter((_,i)=>!ok[i]).join(' and ')}. In binary it's ${split}: the first two bits are the operation (01 BIT, 10 RES, 11 SET), then the bit number, then the register.`;
    }
    btn.onclick=check; next();
  }
  document.addEventListener('DOMContentLoaded',()=>document.querySelectorAll('[data-bit-drill]').forEach(mount));
})();
