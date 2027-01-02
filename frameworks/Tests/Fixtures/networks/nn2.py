from coremltools.models.neural_network import NeuralNetworkBuilder as NB
from coremltools.models import datatypes as D
def nn(name,inputs,build,expect,exact=True,shapes=None,outs=1):
    try:
        d=f'{OUT}/{name}'; os.makedirs(d); want=expect if isinstance(expect,(list,tuple)) else [expect]; on=[f'o{i}' for i in range(len(want))]
        b=NB([(k,D.Array(*v.shape)) for k,v in inputs.items()],[(o,None if exact else D.Array(*np.asarray(w).shape)) for o,w in zip(on,want)],disable_rank5_shape_mapping=exact)
        build(b); ct.utils.save_spec(b.spec,d+'/m.mlmodel'); save(name,inputs,dict(zip(on,want)))
    except Exception as e: bad.append((name,repr(e)[:300])); shutil.rmtree(f'{OUT}/{name}',ignore_errors=True)
i32=np.int32; x=r(2,3,4); y=r(2,3,4); p=abs(x)+.1; im=r(6,9,8); I=im[None]; A='x'; Z='o0'
def simple(name,f,want,**kw): nn(name,kw or {'x':x},f,want)

X=['x']; XY=['x','y']
def two(n,f,w,a=None,b=None): a=x if a is None else a; b=y if b is None else b; nn(n,{'x':a,'y':b},f,w)
yb=r(3,1); ia=R.randint(-9,9,(3,4)).astype(np.float32); ib=R.randint(1,4,(3,4)).astype(np.float32)
for k,f in {'add_broadcastable':np.add,'subtract_broadcastable':np.subtract,'multiply_broadcastable':np.multiply,'divide_broadcastable':np.divide,'floor_div_broadcastable':np.floor_divide,'mod_broadcastable':np.mod,'max_broadcastable':np.maximum,'min_broadcastable':np.minimum}.items(): two(k,lambda B:getattr(B,'add_'+k)('l',XY,Z),f(x,yb),b=yb)
two('pow_broadcastable',lambda B:B.add_pow_broadcastable('l',XY,Z),p**y,a=p)
for k,f in {'ceil':np.ceil,'floor':np.floor,'sign':np.sign,'round':np.round,'exp2':np.exp2,'sin':np.sin,'cos':np.cos,'tan':np.tan,'atan':np.arctan,'sinh':np.sinh,'cosh':np.cosh,'tanh':np.tanh,'asinh':np.arcsinh}.items(): simple(k,lambda B:getattr(B,'add_'+k)('l',A,Z),f(x))
t=np.tanh(x)*.9
for k,f in {'asin':np.arcsin,'acos':np.arccos,'atanh':np.arctanh}.items(): nn(k,{'x':t},lambda B:getattr(B,'add_'+k)('l',A,Z),f(t))
nn('acosh',{'x':p+1},lambda B:B.add_acosh('l',A,Z),np.arccosh(p+1)); simple('erf',lambda B:B.add_erf('l',A,Z),ox('Erf',[x])[0])
e=ox('Erf',[x/np.sqrt(2,dtype=np.float32)])[0]
for m,w in {'EXACT':.5*x*(1+e),'TANH_APPROXIMATION':.5*x*(1+np.tanh(np.sqrt(2/np.pi)*(x+.044715*x**3))),'SIGMOID_APPROXIMATION':x/(1+np.exp(-1.702*x))}.items(): simple('gelu_'+m,lambda B:B.add_gelu('l',A,Z,m),w)
simple('clip',lambda B:B.add_clip('l',A,Z,-.3,.4),np.clip(x,-.3,.4)); simple('clamped',lambda B:B.add_clamped_relu('l',A,Z,.4,.8),np.where(x>0,np.minimum(x,.8),.4*x))
two('equal',lambda B:B.add_equal('l',XY,Z),ia==ib,ia,ib); two('not_equal',lambda B:B.add_not_equal('l',XY,Z),ia!=ib,ia,ib); two('less',lambda B:B.add_less_than('l',XY,Z),ia<ib,ia,ib); two('less_eq',lambda B:B.add_less_than('l',XY,Z,use_less_than_equal=True),ia<=ib,ia,ib); nn('greater_a',{'x':ia},lambda B:B.add_greater_than('l',X,Z,alpha=2.),ia>2); two('greater_eq',lambda B:B.add_greater_than('l',XY,Z,use_greater_than_equal=True),ia>=ib,ia,ib)
za=(ia>0).astype(np.float32); zb=(ib>2).astype(np.float32)
for m,f in {'AND':np.logical_and,'OR':np.logical_or,'XOR':np.logical_xor}.items(): two('log_'+m,lambda B:B.add_logical('l',XY,Z,m),f(za,zb),za,zb)
nn('log_NOT',{'x':za},lambda B:B.add_logical('l',X,Z,'NOT'),1-za)
simple('tile',lambda B:B.add_tile('l',A,Z,reps=[2,1,3]),np.tile(x,(2,1,3))); two('stack',lambda B:B.add_stack('l',XY,Z,axis=-1),np.stack([x,y],-1)); two('concat',lambda B:B.add_concat_nd('l',XY,Z,axis=1),np.concatenate([x,y],1)); two('concat_i',lambda B:B.add_concat_nd('l',XY,Z,axis=1,interleave=True),np.stack([x,y],2).reshape(2,6,4))
ix=np.array([2,0,1],np.float32); two('gather',lambda B:B.add_gather('l',XY,Z,axis=1),x[:,[2,0,1]],b=ix); nd=np.array([[0,1],[1,2],[1,0]],np.float32); nj=nd.astype(int); two('gather_nd',lambda B:B.add_gather_nd('l',XY,Z),x[nj[:,0],nj[:,1]],b=nd); ga=R.randint(0,3,(2,5,4)); two('gather_along',lambda B:B.add_gather_along_axis('l',XY,Z,axis=1),np.take_along_axis(x,ga,1),b=ga.astype(np.float32))
up=r(2,3,4); ex=x.copy(); ex[:,[2,0,1]]+=up; nn('scatter',{'x':x,'y':ix,'u':up},lambda B:B.add_scatter('l',['x','y','u'],Z,axis=1,mode='ADD'),ex); un=r(3,4); ex=x.copy(); ex[nj[:,0],nj[:,1]]=un; nn('scatter_nd',{'x':x,'y':nd,'u':un},lambda B:B.add_scatter_nd('l',['x','y','u'],Z,mode='UPDATE'),ex)
ua=r(2,1,4); sa=np.array([[[0,1,2,0]],[[2,2,1,0]]]); ex=x.copy(); np.put_along_axis(ex,sa,ua,1); nn('scatter_along',{'x':x,'y':sa.astype(np.float32),'u':ua},lambda B:B.add_scatter_along_axis('l',['x','y','u'],Z,axis=1,mode='UPDATE'),ex)
simple('softmax_nd',lambda B:B.add_softmax_nd('l',A,Z,1),ox('Softmax',[x],axis=1)[0]); simple('reverse',lambda B:B.add_reverse('l',A,Z,[True,False,True]),x[::-1,:,::-1]); ex=x.copy(); ex[0,:2]=x[0,:2][::-1]; ex[1]=x[1][::-1]; two('revseq',lambda B:B.add_reverse_sequence('l',XY,Z,batch_axis=0,seq_axis=1),ex,b=np.array([2,3],np.float32))
nn('split',{'x':im},lambda B:B.add_split_nd('l',A,['o0','o1','o2'],axis=0,num_splits=3),np.split(im,3,0)); nn('split_s',{'x':im},lambda B:B.add_split_nd('l',A,['o0','o1'],axis=0,split_sizes=[1,5]),[im[:1],im[1:]])
simple('transpose',lambda B:B.add_transpose('l',(2,0,1),A,Z),x.transpose(2,0,1)); nn('slice_st',{'x':im},lambda B:B.add_slice_static('l',A,Z,begin_ids=[0,-1,1],end_ids=[4,0,0],strides=[2,-2,3],begin_masks=[False]*3,end_masks=[False,False,True]),im[0:4:2,-1:0:-2,1::3])
nn('slice_dy',{'x':im,'b':np.array([0,2,1],np.float32)},lambda B:B.add_slice_dynamic('l',['x','b'],Z,end_ids=[4,9,0],strides=[2,2,3],begin_masks=[False]*3,end_masks=[False,False,True]),im[0:4:2,2:9:2,1::3]); nn('slice_sz',{'x':im,'b':np.array([3],np.float32)},lambda B:B.add_slice_by_size('l',['x','b'],Z,axis=1,size=4),im[:,3:7])
nn('sliding',{'x':im},lambda B:B.add_sliding_windows('l',A,Z,axis=1,window_size=3,step=2),np.stack([im[:,i:i+3] for i in range(0,7,2)],1)); nn('topk',{'x':x},lambda B:B.add_topk('l',X,['o0','o1'],k=2,axis=2),[-np.sort(-x,2)[...,:2],np.argsort(-x,2)[...,:2]]); simple('argmax',lambda B:B.add_argmax('l',A,Z,1,keepdims=False),np.argmax(x,1)); simple('argmin',lambda B:B.add_argmin('l',A,Z,1),np.argmin(x,1)[:,None]); simple('argsort',lambda B:B.add_argsort('l',A,Z,axis=1,descending=True),np.argsort(-x,1))
AA=r(2,1,4,5); BB=r(3,5,6); two('matmul',lambda B:B.add_batched_mat_mul('l',XY,Z),AA@BB,AA,BB); WW=r(5,6); bb=r(6); nn('matmul_w',{'x':AA},lambda B:B.add_batched_mat_mul('l',X,Z,weight_matrix_rows=5,weight_matrix_columns=6,W=WW,bias=bb),AA@WW+bb)
simple('shape',lambda B:B.add_get_shape('l',A,Z),np.array(x.shape)); nn('load',{'x':x},lambda B:(B.add_load_constant_nd('k','k',y,[2,3,4]),B.add_add_broadcastable('l',['x','k'],Z)),x+y); simple('fill_like',lambda B:B.add_fill_like('l',A,Z,1.5),x*0+1.5); nn('fill_st',{'x':x},lambda B:(B.add_fill_static('k','k',[3,4],2.),B.add_add_broadcastable('l',['x','k'],Z)),x+2)
yy=r(2,3,4); q=r(3,1); two('bcast_like',lambda B:B.add_broadcast_to_like('l',XY,Z),np.broadcast_to(q,(2,3,4)),q,yy); nn('bcast_st',{'x':q},lambda B:B.add_broadcast_to_static('l',A,Z,[2,3,4]),np.broadcast_to(q,(2,3,4)))
s1=r(1,3,1,4); nn('squeeze',{'x':s1},lambda B:B.add_squeeze('l',A,Z,axes=[0]),s1[0]); nn('squeeze_all',{'x':s1},lambda B:B.add_squeeze('l',A,Z,squeeze_all=True),s1[0,:,0]); simple('expand',lambda B:B.add_expand_dims('l',A,Z,[1,-1]),x[:,None,...,None]); simple('flat2d',lambda B:B.add_flatten_to_2d('l',A,Z,axis=1),x.reshape(2,12)); simple('reshape_st',lambda B:B.add_reshape_static('l',A,Z,[3,-1]),x.reshape(3,8)); simple('rank_p',lambda B:B.add_rank_preserving_reshape('l',A,Z,[0,-1,2]),x.reshape(2,6,2)); two('reshape_like',lambda B:B.add_reshape_like('l',XY,Z),x.reshape(4,6),b=r(4,6)); two('reshape_dy',lambda B:B.add_reshape_dynamic('l',XY,Z),x.reshape(4,6),b=np.array([4,-1],np.float32))
simple('pad',lambda B:B.add_constant_pad('l',X,Z,value=.5,pad_to_given_output_size_mode=False,pad_amounts=[0,0,1,0,2,3]),np.pad(x,((0,0),(1,0),(2,3)),constant_values=.5))
red={'sum':np.sum,'mean':np.mean,'prod':np.prod,'max':np.max,'min':np.min,'l1':lambda a,axis,keepdims:abs(a).sum(axis=axis,keepdims=keepdims),'l2':lambda a,axis,keepdims:np.sqrt((a*a).sum(axis=axis,keepdims=keepdims)),'sumsquare':lambda a,axis,keepdims:(a*a).sum(axis=axis,keepdims=keepdims),'logsumexp':lambda a,axis,keepdims:np.log(np.exp(a).sum(axis=axis,keepdims=keepdims))}
for k,f in red.items(): simple('red_'+k,lambda B:getattr(B,'add_reduce_'+k)('l',A,Z,axes=[0,2],keepdims=False),f(x,axis=(0,2),keepdims=False))
nn('red_all',{'x':x},lambda B:B.add_reduce_sum('l',A,Z,keepdims=False,reduce_all=True),x.sum().reshape(1))
z=(x>0).astype(np.float32); nn('nonzero',{'x':z},lambda B:B.add_where_nonzero('l',A,Z),np.argwhere(z)); sq=r(2,5,6); nn('band',{'x':sq},lambda B:B.add_matrix_band_part('l',A,Z,num_lower=1,num_upper=2),np.triu(np.tril(sq,2),-1)); nn('tril',{'x':sq},lambda B:B.add_lower_triangular('l',A,Z,k=1),np.tril(sq,1)); nn('triu',{'x':sq},lambda B:B.add_upper_triangular('l',A,Z,k=-1),np.triu(sq,-1)); nn('where',{'c':z,'x':x,'y':y},lambda B:B.add_where_broadcastable('l',['c','x','y'],Z),np.where(z,x,y))
g=r(3,4); nn('layernorm',{'x':x},lambda B:B.add_layer_normalization('l',A,Z,[3,4],g,g,eps=1e-3),ox('LayerNormalization',[x,g,g],axis=1,epsilon=1e-3)[0]); nn('onehot',{'x':np.array([[1,0,3]],np.float32)},lambda B:B.add_one_hot('l',X,Z,one_hot_vector_size=4,axis=-1,on_value=5.,off_value=-1.),np.eye(4)[np.array([[1,0,3]])]*6-1); simple('cumsum',lambda B:B.add_cumsum('l',X,Z,axis=1,reverse=True,exclusive=True),np.cumsum(x[:,::-1],1)[:,::-1]-x)
v=r(1,2,5,6,7); w3=r(3,2,3,2,2); nn('conv3d',{'x':v},lambda B:B.add_convolution3d('l',2,3,3,2,2,w3,None,False,stride_height=2,padding_mode='same',input_name=A,output_name=Z),ox('Conv',[v,w3],strides=[1,2,1],auto_pad='SAME_UPPER')[0]); nn('pool3d',{'x':v},lambda B:B.add_pooling3d('l',A,Z,'AVERAGE',2,2,2,stride_depth=1,stride_height=2,stride_width=1,padding_mode='valid'),ox('AveragePool',[v],kernel_shape=[2,2,2],strides=[1,2,1])[0]); nn('gpool3d',{'x':v},lambda B:B.add_global_pooling3d('l',A,Z,'MAX'),v.max((2,3,4),keepdims=True))
WE=r(7,3); nn('embed',{'x':np.array([[1,5],[0,6]],np.float32)},lambda B:B.add_embedding_nd('l',A,Z,7,3,WE.T) if False else None,0) if False else None
nn('embed_nd',{'x':np.array([[[1],[5]],[[0],[6]]],np.float32)},lambda B:B.add_embedding_nd('l',A,Z,7,3,WE.T.copy()),WE[np.array([[1,5],[0,6]])])
bx=np.array([[[5,5,4,4],[5.2,5,4,4],[20,20,6,6],[5,5,4.1,4]]],np.float32); sc=np.array([[[.9,.1],[.8,.2],[.3,.7],[.2,.85]]],np.float32); nn('nms',{'x':bx,'y':sc},lambda B:B.add_nms('l',XY,['o0','o1','o2','o3'],iou_threshold=.5,score_threshold=.1,max_boxes=3,per_class_suppression=True),[bx[:,[0,3,2]],sc[:,[0,3,2]],np.array([[0,3,2]]),np.array([3])])
# control flow and few-bit weights
def branch(B):
    B.add_reduce_sum('s','x','s',reduce_all=True); B.add_greater_than('g',['s'],'c',alpha=1e3); l=B.add_branch('b','c'); i=NB(nn_spec=l.branch.ifBranch); i.add_activation('i','LINEAR','x',Z,[1.,0.]); e=NB(nn_spec=l.branch.elseBranch); e.add_activation('e','LINEAR','x',Z,[3.,1.])
simple('branch',branch,x*3+1)
def loop(B):
    B.add_copy('c','x','a'); l=B.add_loop('l',max_iterations=5); b=NB(nn_spec=l.loop.bodyNetwork); b.add_activation('h','LINEAR','a','h',[.5,0.]); b.add_add_broadcastable('p',['h','x'],'n'); b.add_copy('c2','n','a'); B.add_copy('z','a',Z)
a=x
for _ in range(5): a=a*.5+x
simple('loop',loop,a)
import coremltools.models.neural_network.quantization_utils as Q
Wq=r(40,20); vv=r(20)
for bits,mode in ((8,'linear'),(8,'linear_symmetric'),(4,'linear'),(3,'kmeans_lut'),(16,'linear')):
    try:
        b=NB([('x',D.Array(20))],[('o0',None)],disable_rank5_shape_mapping=True); b.add_inner_product('d',Wq,None,20,40,False,'x','o0'); s=ct.utils._convert_neural_network_spec_weights_to_fp16(b.spec) if bits==16 else Q._quantize_spec_weights(b.spec,bits,{'kmeans_lut':'_lookup_table_quantization_kmeans','linear':'_linear_quantization','linear_symmetric':'_linear_quantization_symmetric'}[mode])
        m=s.neuralNetwork.layers[0].innerProduct.weights; d=f'{OUT}/q{bits}{mode}'; os.makedirs(d); ct.utils.save_spec(s,d+'/m.mlmodel')
        if bits==16: W=np.frombuffer(m.float16Value,np.float16).astype(np.float32)
        else:
            c=np.unpackbits(np.frombuffer(m.rawValue,np.uint8))[:800*bits].reshape(800,bits)@(1<<np.arange(bits)[::-1]); q=m.quantization
            if 'lut' in mode: W=np.array(q.lookupTableQuantization.floatValue)[c]
            else: n=len(q.linearQuantization.scale); W=(c.reshape(n,-1)*np.array(q.linearQuantization.scale)[:,None]+np.array(q.linearQuantization.bias)[:,None])
        save(f'q{bits}{mode}',{'x':vv},{'o0':W.reshape(40,20)@vv})
    except Exception as ex: bad.append((f'q{bits}{mode}',repr(ex)[:300]))
