"""Builds proofs.js, the data of the walkthrough of the proofs (index.html).

For each line of a proof, it has the facts and the goal before the line, and the goals
after it, as given by Lean (States.lean). The explanations are written below.

Usage (in the folder lean, after `lake build`):  python3 walkthrough/build.py
"""
import json,os,re,subprocess,tempfile

HERE=os.path.dirname(os.path.abspath(__file__)); LEAN=os.path.dirname(HERE)
FILES={'S':'MaQSharp/Soundness.lean','C':'MaQSharp/Canon.lean'}
src={};tac={}
for k,f in FILES.items():
    src[k]=open(os.path.join(LEAN,f)).read().split('\n')
    with tempfile.TemporaryDirectory() as d:
        o=os.path.join(d,'states.json')
        subprocess.run(['lake','env','lean','--run','walkthrough/States.lean',f,o],cwd=LEAN,check=True)
        tac[k]=json.load(open(o))

# nodes of the syntax tree that only group other tactics
SKIP=('tacticSeq','byTactic','cdot','paren','«tactic_<;>_»x','null','inductionAlt','first')
def block(f,name):
    L=src[f]; a=next(i for i,l in enumerate(L) if re.search(r'^(private |protected |noncomputable )*(theorem|lemma|def|structure|inductive|abbrev) '+re.escape(name)+r'(?![\w.\'])',l))
    b=a+1
    while b<len(L) and (L[b]=='' or L[b][0] in ' |·') : b+=1
    while L[b-1]=='': b-=1
    return a,b
def states(f,a,b):
    T=[t for t in tac[f] if a<t['l']<=b and not any(k in t['k'] for k in SKIP) and t['b']]
    out=[]
    for n in range(a+1,b+1):
        H=sorted([t for t in T if t['l']==n],key=lambda t:(t['c'],-(t['el']*1000+t['ec'])))
        if not H: out.append(None); continue
        first=H[0]; last=first
        for t in H:
            if (t['l'],t['c'])>=(last['el'],last['ec']): last=t
        # the same tactic may be elaborated twice
        out.append((first['b'],last['a']))
    return out
def hyps(g):
    pre,_,tgt=g.partition('⊢ '); case=None; h=[]
    for l in pre.rstrip('\n').split('\n'):
        if l.startswith('case '): case=l[5:]; continue
        if not l: continue
        if l[0]==' ' and h: h[-1]+='\n'+l
        else: h.append(l)
    return case,h,tgt
def noise(h): 
    n=h.split(' :')[0]
    return '✝' in n and 'inst' in n or re.fullmatch(r'[\wα-ω ✝]+',n) is not None and bool(re.search(r': Type',h))
def item(route,f,names,title,text,notes={}):
    names=names if isinstance(names,list) else [names]
    code=[];st=[];strs=[]
    first=None
    for nm in names:
        a,b=block(f,nm)
        if first is None: first=a+1
        if code: code.append(''); st.append(None)
        code+=src[f][a:b]; st+=states(f,a,b)
    o=[]
    for s in st:
        if s is None: o.append(0); continue
        bf,af=s; c,h,t=hyps(bf[0])
        o.append({'c':c,'h':[x for x in h if not noise(x)],'m':[x for x in h if noise(x)],'t':t,'n':len(bf),
                  'a':[[hyps(g)[0],hyps(g)[2]] for g in af]})
    N={}
    for k,v in notes.items():
        i=[j for j,l in enumerate(code) if k in l]; assert i,(names,k); j=i[0]; j=next(q for q in range(j,len(o)) if o[q]); N[j]=(N[j]+' ' if j in N else '')+v
    return dict(route=route,file={'S':'Soundness.lean','C':'Canon.lean'}[f],line=first,name=names[0],title=title,text=text,code=code,states=o,notes=N,idea=IDEAS.get(names[0],''),proof=any(o))
# the intuition behind some of the lemmas
IDEAS={
'Act':'Think of a program as a decision tree: the steps are quantum, and the classical part only decides which one is next.',
'norm2':'The tool works with formulas on a and b, not with numbers. Hence, it is enough to be cautious: if it does not know something, it stops.',
'Rel':'Two people do the same calculation, one with numbers and one with letters, which are simplified on the way. Replacing the letters must give the same state, up to a factor that does not matter.',
'norm2_ne_zero':'If a formula gives something different from 0 for some value, it is not the formula 0.',
'not_pruned':'To prune a branch is to say “this never happens”. If it happens for some value, the formula of its probability is not 0, so the tool cannot prune it.',
'same_split':'Like a table with two proportional rows: it is enough to keep one row and the proportion.',
'act_ne_zero':'A gate can be undone. If it gave 0, undoing it would also give 0, but the state was not 0.',
'simulation':'The symbolic execution is the shadow of the real one: each step of one has a step of the other. The shadow may take extra steps, but it never misses one.',
'cond_sound':'An equality between formulas is still true when the letters are replaced by numbers. The only delicate part is to undo the simplifications first.',
'check_sound':'If the tool has checked all the possible ends, and every real end is one of them, none is left unchecked.',
'Form.mono':'Without negations, a formula never stops being true when more things are true.',
'mc_sound':'The shadow follows the real execution forever, so what was checked on the shadow holds for the real one.',
'gt':'Like reducing a fraction: 2/4 and 1/2 are the same, and the same way of writing it is always chosen.',
'sqC_rec':'When the exponent changes, the sizes draw a valley: they go down, reach the bottom, and go up again.',
'unitPow_spec':'It walks downhill until no step is better.',
'pow_grow':'In a valley with a single bottom, if both sides go up, you are at the bottom.',
'best_unique':'If two candidates win the same contest and there are no ties, they are the same one.',
'zscale_spec':'This is the step that reduces the fraction: everything in common is removed.',
'canon_unique_ne':'Without common factors, two ways of writing the same state can only differ in a unit. The choice of the best first amplitude also fixes this unit.',
}

I=[]
A=lambda *a,**k:I.append(item(*a,**k))
A(1,'S',['Act','Prog','Step'],'What a program is','In each classical configuration, a program gives its next action: a gate, a measurement, a test of |0⟩, a random value, or the end. Step is a step of the execution for a value of the amplitudes, with complex numbers. A result of a measurement is only possible if the projected vector is not 0.')
A(1,'S',['norm2','Same','Tool','TStep','Stuck'],'What the tool does','Same means that two vectors are the same state up to nonzero factors. We only assume that the canonical form of the tool keeps the state, and that an expression that reduces to 0 is 0. TStep is a symbolic step. Stuck means that a test is not decided for every value.')
A(1,'S',['Cond','Cond.tool','Cond.real'],'What a condition is','Cond.tool is what the tool checks: an identity between expressions. Cond.real is what we want: the qubit is separated and its state is w, up to a factor.')
A(1,'S','Rel','The relation between both executions','This is the main idea. The state u for a value comes from a symbolic vector U, without simplifications, which is equal to the vector s of the tool up to nonzero factors. The proof shows that every step keeps this relation.')
A(1,'S','norm2_ne_zero','If the state is not 0, neither is its norm','If the vector is not 0 for some value of the amplitudes, the expression of its squared norm cannot be 0.',{'intro h0':'By contradiction: suppose that the expression is 0.','Finset.sum_eq_zero_iff':'A sum of squares is 0 only if all its terms are 0.'})
A(1,'S','not_pruned','No possible branch is pruned','If a branch is possible for a value, the tool does not prune it. In App. A, this is the paragraph “Second, the run is explored”.',{'intro hz':'Suppose that the tool prunes it: the norm reduces to 0.','have h1':'The equality of the paper: f f̄ ‖U‖² = g ḡ ‖s‖².','T.sound':'Since ‖s‖² is 0, the right-hand side is 0.','exact mul_ne_zero':'The left-hand side is not, because R is an integral domain. This is a contradiction.'})
A(1,'S','same_factor','Division by a common factor','Removing a nonzero common factor does not change the state.')
A(1,'S','same_split','Splitting of a qubit','If the amplitudes with the qubit at 0 and at 1 are always in the same proportion, the qubit can be split, and the state is the same up to the factor x.',{'cases hb':'Two cases, for the bit of the qubit.','have h1':'If the bit is 1, the proportion p·y = x·q is used.'})
A(1,'S','notZero_sound','“It is not in |0⟩” holds for every value','When the tool decides that a qubit is not in |0⟩, this is true for every value of the amplitudes.',{'the qubit is in |1⟩':'First case: no term has the qubit at 0.','amplitudes of the block are numbers':'Second case: the amplitudes of its block are numbers, so they do not depend on the value.'})
A(1,'S','act_ne_zero','The state is not 0 after a gate','Gates are invertible, so a state that is not 0 is still not 0.')
A(1,'S','simulation','The tool follows every step','This is the core of the proof. If the states are related and the tool is not stuck, every step for a value has a symbolic step, and the resulting states are related. There is a case for each kind of action.',{'gate hc':'Gate: it is applied to both states.','@meas':'Measurement: the branch is not pruned, by not_pruned.','@test0':'The qubit is in |0⟩. If the tool did not prove it, it would be stuck, or it would answer that the qubit is not in |0⟩. Neither is possible.','@test1':'The qubit is not in |0⟩: the symmetric argument.','draw c':'Random value: the quantum state does not change.'})
A(1,'S','cond_sound','What the tool checks is true','If the condition holds as a symbolic identity, it holds for the value. In App. A, this is the paragraph “Finally”.',{'have key':'The identity between U and w, without the simplifications.','apply mul_left_cancel':'Multiply by f, to use f·U = g·s, and then cancel f. This step needs that R is an integral domain.','refine ⟨fun b =>':'The state of the other qubits: U divided by w, at a bit j where w is not 0.','| state w':'The same argument for the whole state.','| and a b':'Conjunction and disjunction: the result for each part.'})
A(1,'S','simulation_star','The same for whole executions','By induction on the number of steps, with simulation in each one.')
A(1,'S','Check','What it means that check answers “holds”','No reachable configuration gets stuck, and the condition holds in all the final ones.')
A(1,'S','check_sound','Proposition 1, for check','The final result puts the pieces together, in three steps.',{'have h0':'The initial states are related.','obtain ⟨s':'The tool also reaches this configuration, with a related state.','exact cond_sound':'It has checked the condition there, so the condition holds for the value.'})
A(1,'S','Form.mono','LTL formulas without negations','If each symbolic condition implies the real one, the same holds for the formula, since the temporal operators without negations keep the implication.')
A(1,'S','mc_sound','Proposition 1, for mc','Like check_sound, but the executions may be infinite. The symbolic execution that follows the real one is built position by position.',{'let G':'G n s: after n steps, the tool can be in s, related to the state for the value.','have hstep':'From position n to position n+1, by simulation.','choose! nx':'A successor is chosen in each position.','let q':'They give the whole symbolic execution.','refine Form.mono':'The tool checked the formula on this execution, so it holds on the real one.'})
A(2,'C',['gt','rotW','bestRot','rotF','pick','unitDown','unitPow','lead','smul','unitN','zscale','phase','canon'],'The functions, as in Maude','The canonical form divides by the greatest common divisor, multiplies by the best power of 1+√2, and takes the rotation ωʲ with the largest first amplitude. Compare these functions with those of the same names in qsharp-state.maude.')
A(2,'C',['Proportional','NonZero'],'What it means to be the same state','Two blocks are proportional if they are equal after multiplying each one by a nonzero number.')
A(2,'C','rotF_max','The chosen rotation is the largest','None of the eight rotations ωʲ gives a first amplitude larger than the chosen one.')
A(2,'C','sqC_rec','The sum of squares is convex','The equality q₍ₖ₋₁₎ + q₍ₖ₊₁₎ = 6·qₖ of the paper. Hence, there are at most two minima.')
A(2,'C','unitPow_spec','The search finds a local minimum','The power of 1+√2 that the tool computes cannot be improved by increasing or decreasing the exponent.')
A(2,'C','pow_grow','A local minimum is the only one','By convexity, the sum of squares only grows when moving away from the minimum.')
A(2,'C','Best','What it means to be the best amplitude','c is better than or as good as all its products by units.')
A(2,'C','best_canon','The chosen first amplitude is the best one','Every unit is ωʲ(1+√2)ᵏ, so the two previous results are put together.')
A(2,'C','best_unique','The best amplitude is unique','If c and c·e are both the best of the same family, they are equal.')
A(2,'C','zscale_spec','The greatest common divisor is removed','The result is primitive: only units divide it.')
A(2,'C','canon_spec','Shape of a canonical form','The block is g times its canonical form, which is primitive and whose first amplitude is the best one.')
A(2,'C','canon_unique_ne','The result, for blocks that are not 0','The whole argument of the paper.',{'· intro h':'From left to right: if the canonical forms are equal, the blocks are proportional.','· rintro ⟨f':'From right to left: start from f·v = h·w.','have d1':'Since the canonical forms are primitive, a divides b…','have d2':'…and b divides a.','obtain ⟨u':'Hence, they only differ in a unit u.','have e4':'The first amplitudes of both are the best one, and the best one is unique.','have e5':'Thus, u = 1, and the canonical forms are equal.'})
A(2,'C','canon_unique','Proposition 2','It adds the case of the block 0, which is its own canonical form.')
with open(os.path.join(HERE,'proofs.js'),'w') as f:
    f.write('const PROOFS=[\n'+',\n'.join(json.dumps(i,ensure_ascii=False,separators=(',',':')) for i in I)+'\n];\n')
print(len(I),'items')
