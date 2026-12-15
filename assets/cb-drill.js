// CB decoding drill: given the byte after CB, name the operation and the register.
// Usage: <div data-cb-drill></div> for 00-1F, or <div data-cb-drill="64"></div> for 00-3F.
(function(){
  const R8=['B','C','D','E','H','L','[HL]','A'], ALL=['RLC','RRC','RL','RR','SLA','SRA','SWAP','SRL'];
  const hex=n=>n.toString(16).toUpperCase().padStart(2,'0'), bin=n=>n.toString(2).padStart(8,'0');
  function mount(el){
    const mk=t=>document.createElement(t);
    const prompt=mk('p'), form=mk('p'), out=mk('p'), tally=mk('p'), op=mk('select'), reg=mk('select'), btn=mk('button');
    out.setAttribute('aria-live','polite'); tally.className='quiz-score';
    [op,reg,btn].forEach(x=>x.style.font='inherit'); op.setAttribute('aria-label','Operation'); reg.setAttribute('aria-label','Register');
    const n=+el.dataset.cbDrill||32, OPS=ALL.slice(0,n/8);
    OPS.forEach(o=>op.add(new Option(o))); R8.forEach(r=>reg.add(new Option(r)));
    form.append(op,' ',reg,' ',btn); el.append(prompt,form,out,tally);
    let b,solved,tried,right=0,seen=0;
    function next(){
      b=Math.floor(Math.random()*n); solved=tried=false; out.textContent=''; btn.textContent='Check';
      prompt.innerHTML=`<code>CB ${hex(b)}</code>: what does it do?`;
    }
    function check(){
      if(solved) return next();
      const wo=b>>3, wr=b&7, okO=op.selectedIndex===wo, okR=reg.selectedIndex===wr;
      if(!tried){ seen++; if(okO&&okR) right++; tried=true; }
      tally.textContent=`First-try: ${right} / ${seen}`;
      const bits=bin(b);
      if(okO&&okR){ solved=true; btn.textContent='Next'; out.textContent=`Correct: ${OPS[wo]} ${R8[wr]}. ${bits.slice(0,2)} ${bits.slice(2,5)} ${bits.slice(5)}.`; }
      else out.textContent=`Not yet: check the ${!okO&&!okR?'operation and the register':!okO?'operation':'register'}. In binary it's ${bits.slice(0,2)} ${bits.slice(2,5)} ${bits.slice(5)}: the middle three bits are the operation, and the last three are the register.`;
    }
    btn.onclick=check; next();
  }
  document.addEventListener('DOMContentLoaded',()=>document.querySelectorAll('[data-cb-drill]').forEach(mount));
})();
