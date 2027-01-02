"""Writes models of a layer or two with coremltools, and next to each what ONNX Runtime or NumPy makes of its input.
usage: gen.py <mil1.py and so on> <folder for them>"""
import numpy as np, json, os, shutil, sys, logging, warnings
warnings.filterwarnings('ignore'); logging.disable(logging.CRITICAL)
import coremltools as ct
from coremltools.converters.mil.mil import Builder as mb, types
from coremltools.converters.mil.mil.builder import Builder
import onnx, onnxruntime as ort
from onnx import helper as HH, TensorProto as T
OUT=sys.argv[2]+'/'+os.path.basename(sys.argv[1])[:-3]; shutil.rmtree(OUT,ignore_errors=True); os.makedirs(OUT)
R=np.random.RandomState(7)
def r(*s): return R.randn(*s).astype(np.float32)
def ox(op,inputs,n=1,version=17,**attrs):
    names=[f'i{k}' if x is not None else '' for k,x in enumerate(inputs)]; outs=[f'o{k}' for k in range(n)]
    g=HH.make_graph([HH.make_node(op,names,outs,**attrs)],'g',[HH.make_tensor_value_info(f'i{k}',HH.np_dtype_to_tensor_dtype(x.dtype),x.shape) for k,x in enumerate(inputs) if x is not None],[HH.make_empty_tensor_value_info(o) for o in outs])
    m=HH.make_model(g,opset_imports=[HH.make_opsetid('',version)]); m.ir_version=8
    s=ort.InferenceSession(m.SerializeToString(),providers=['CPUExecutionProvider'])
    return s.run(None,{f'i{k}':x for k,x in enumerate(inputs) if x is not None})
bad=[]
def save(name,inputs,outs):
    d=f'{OUT}/{name}'
    def j(a): a=np.asarray(a,dtype=np.float64); return {'shape':list(a.shape),'data':[float(x) for x in a.ravel()]}
    json.dump({'in':{k:j(v) for k,v in inputs.items()},'out':{k:j(v) for k,v in outs.items()}},open(d+'/case.json','w'))
def mil(name,inputs,build,expect,target=ct.target.iOS17,**kw):
    """inputs: dict of arrays; build(mb, *vars)->var(s); expect: list of arrays"""
    try:
        d=f'{OUT}/{name}'; os.makedirs(d)
    except FileExistsError: bad.append((name,'twice')); return
    try:
        ks=list(inputs); loc={}
        exec('def fn('+','.join(ks)+'): return build('+','.join(ks)+')',{'build':build},loc); fn=loc['fn']
        prog=mb.program(input_specs=[mb.TensorSpec(shape=v.shape,dtype=types.int32 if v.dtype==np.int32 else types.float) for v in inputs.values()],opset_version=target)(fn)
        outs=prog.functions['main'].outputs
        pipe=kw.get('pipe') or ct.PassPipeline.EMPTY
        m=ct.convert(prog,source='milinternal',convert_to='mlprogram',pass_pipeline=pipe,minimum_deployment_target=target,compute_precision=kw.get('precision',ct.precision.FLOAT32),skip_model_load=True)
        if kw.get('after'): m=kw['after'](m)
        m.save(d+'/m.mlpackage'); names=[o.name for o in m.get_spec().description.output]
        want=expect if isinstance(expect,(list,tuple)) else [expect]
        assert len(names)==len(want),(names,len(want))
        save(name,inputs,dict(zip(names,want)))
    except Exception as e: bad.append((name,repr(e)[:300])); shutil.rmtree(f'{OUT}/{name}',ignore_errors=True)
exec(open(sys.argv[1]).read())
print(len(os.listdir(OUT)),'cases'); [print('BAD',*b) for b in bad]
