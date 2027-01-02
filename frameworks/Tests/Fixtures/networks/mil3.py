i32=np.int32; x=r(2,3,4); im=r(2,6,8,4); I18=ct.target.iOS18
ix=np.array([2,0,-1],i32); mil('gather',{'x':x,'i':ix},lambda x,i:mb.gather(x=x,indices=i,axis=1),x[:,[2,0,2]]); ix2=np.array([[1,0],[2,2]],i32); mil('gather_b',{'x':x,'i':ix2},lambda x,i:mb.gather(x=x,indices=i,axis=1,batch_dims=1),np.stack([x[k][ix2[k]] for k in (0,1)]))
mil('gather2',{'x':x,'i':ix2},lambda x,i:mb.gather(x=x,indices=i,axis=1),x[:,ix2])
ga=R.randint(0,3,(2,5,4)).astype(i32); mil('gaa',{'x':x,'i':ga},lambda x,i:mb.gather_along_axis(x=x,indices=i,axis=1),np.take_along_axis(x,ga,1))
nd=np.array([[0,1],[1,2],[1,0]],i32); mil('gnd',{'x':x,'i':nd},lambda x,i:mb.gather_nd(x=x,indices=i),x[nd[:,0],nd[:,1]]); ndb=np.array([[[1,2]],[[0,3]]],i32); mil('gndb',{'x':x,'i':ndb},lambda x,i:mb.gather_nd(x=x,indices=i,batch_dims=1),np.stack([x[0][[1],[2]],x[1][[0],[3]]]))
up=r(2,2,4); si=np.array([2,0],i32)
for mo,f in {'add':np.add,'update':None,'mul':np.multiply,'max':np.maximum}.items():
    e=x.copy(); 
    for j,s in enumerate(si): e[:,s]=up[:,j] if f is None else f(e[:,s],up[:,j])
    mil('scatter_'+mo,{'x':x,'i':si,'u':up},lambda x,i,u:mb.scatter(data=x,indices=i,updates=u,axis=1,mode=mo),e)
un=r(3,4); e=x.copy(); np.add.at(e,(nd[:,0],nd[:,1]),un); mil('snd',{'x':x,'i':nd,'u':un},lambda x,i,u:mb.scatter_nd(data=x,indices=i,updates=u),e)
sa=np.array([[[0,1,2,0]],[[2,2,1,0]]],i32); ua=r(2,1,4); e=x.copy(); np.put_along_axis(e,sa,ua,1); mil('saa',{'x':x,'i':sa,'u':ua},lambda x,i,u:mb.scatter_along_axis(data=x,indices=i,updates=u,axis=1,mode='update'),e)
sq=r(2,5,6); mil('band',{'x':sq},lambda x:mb.band_part(x=x,lower=1,upper=2),np.triu(np.tril(sq,2),-1))
for ex in (0,1):
    for rv in (0,1):
        y=x[:,::-1] if rv else x; c=np.cumsum(y,1)-(y if ex else 0); mil(f'cumsum{ex}{rv}',{'x':x},lambda x:mb.cumsum(x=x,axis=1,exclusive=bool(ex),reverse=bool(rv)),c[:,::-1] if rv else c)
mil('fill',{'x':x},lambda x:mb.add(x=x,y=mb.fill(shape=[3,4],value=2.5)),x+2.5); mil('fill_like',{'x':x},lambda x:mb.fill_like(ref_tensor=x,value=1.5),x*0+1.5)
z=(x>0).astype(np.float32); mil('nonzero',{'x':z},lambda x:mb.non_zero(x=x),np.argwhere(z))
oh=np.array([[1,0,3]],i32); mil('onehot',{'i':oh},lambda i:mb.one_hot(indices=i,one_hot_vector_size=4,axis=1,on_value=5,off_value=-1),np.moveaxis(np.eye(4)[oh]*6-1,-1,1))
mil('pad',{'x':x},lambda x:mb.pad(x=x,pad=[1,0,2,3],constant_val=.5),np.pad(x,((0,0),(1,0),(2,3)),constant_values=.5)); mil('pad_r',{'x':im},lambda x:mb.pad(x=x,pad=[2,1,3,2],mode='reflect'),np.pad(im,((0,0),(0,0),(2,1),(3,2)),mode='reflect')); mil('pad_e',{'x':im},lambda x:mb.pad(x=x,pad=[2,1,3,2],mode='replicate'),np.pad(im,((0,0),(0,0),(2,1),(3,2)),mode='edge'))
mil('range',{'e':np.array([7.5],np.float32)},lambda e:mb.range_1d(start=1.,end=mb.squeeze(x=e),step=2.),np.arange(1,7.5,2)); mil('tile',{'x':x},lambda x:mb.tile(x=x,reps=[2,1,3]),np.tile(x,(2,1,3)))
mil('argsort',{'x':x},lambda x:mb.argsort(x=x,axis=1,ascending=True),np.argsort(x,1)); mil('topk',{'x':x},lambda x:mb.topk(x=x,k=2,axis=2),[-np.sort(-x,2)[...,:2],np.argsort(-x,2)[...,:2]])
bx=np.array([[[5,5,4,4],[5.2,5,4,4],[20,20,6,6],[5,5,4.1,4]]],np.float32); sc=np.array([[[.9,.1],[.8,.2],[.3,.7],[.2,.85]]],np.float32)
mil('nms',{'b':bx,'s':sc},lambda b,s:mb.non_maximum_suppression(boxes=b,scores=s,iou_threshold=.5,score_threshold=.1,max_boxes=3,per_class_suppression=True),[bx[:,[0,3,2]],sc[:,[0,3,2]],np.array([[0,3,2]]),np.array([3])],target=ct.target.iOS15)
mil('flatten',{'x':im},lambda x:mb.flatten2d(x=x,axis=2),im.reshape(12,-1)); mil('shape',{'x':im},lambda x:mb.shape(x=x),np.array(im.shape)); y=r(2,3,4)
mil('concat',{'x':x,'y':y},lambda x,y:mb.concat(values=(x,y),axis=1),np.concatenate([x,y],1)); mil('concat_i',{'x':x,'y':y},lambda x,y:mb.concat(values=(x,y),axis=1,interleave=True),np.stack([x,y],2).reshape(2,6,4)); mil('stack',{'x':x,'y':y},lambda x,y:mb.stack(values=(x,y),axis=-1),np.stack([x,y],-1))
mil('split',{'x':im},lambda x:mb.split(x=x,num_splits=3,axis=1),np.split(im,3,1)); mil('split_s',{'x':im},lambda x:mb.split(x=x,split_sizes=[1,5],axis=1),[im[:,:1],im[:,1:]])
d2=r(2,8,3,2); t=d2.reshape(2,2,2,2,3,2).transpose(0,3,4,1,5,2).reshape(2,2,6,4); mil('d2s',{'x':d2},lambda x:mb.depth_to_space(x=x,block_size=2),t); mil('s2d',{'x':t},lambda x:mb.space_to_depth(x=x,block_size=2),d2); ps=ox('DepthToSpace',[d2],blocksize=2,mode='CRD')[0]; mil('pshuf',{'x':d2},lambda x:mb.pixel_shuffle(x=x,upscale_factor=2),ps); mil('punshuf',{'x':ps},lambda x:mb.pixel_unshuffle(x=x,downscale_factor=np.uint32(2)),d2)
mil('s2b',{'x':im},lambda x:mb.batch_to_space(x=mb.space_to_batch(x=x,block_shape=[2,2],paddings=[[1,1],[2,0]]),block_shape=[2,2],crops=[[1,1],[2,0]]),im); mil('s2b1',{'x':im},lambda x:mb.space_to_batch(x=x,block_shape=[2,2],paddings=[[0,0],[0,0]]),np.concatenate([im[:,:,a::2,b::2] for a in(0,1) for b in(0,1)]))
mil('expand',{'x':x},lambda x:mb.expand_dims(x=x,axes=[1,-1]),x[:,None,...,None]); mil('squeeze',{'x':r(1,3,1,4)},lambda x:mb.squeeze(x=x,axes=[0]),R.__class__(7).randn(1) if False else None) if False else None
mil('reshape',{'x':im},lambda x:mb.reshape(x=x,shape=[2,-1,4]),im.reshape(2,-1,4)); mil('reshape_like',{'x':r0,'a':r(2,3,4),'b':r(1,5,6)},lambda x,a,b:mb.reshape_like(x=x,ref_tensors=(a,b),begins=(0,1),ends=(2,0),end_masks=(False,True)),r0.reshape(2,3,5,6)) if (r0:=r(6,30)) is not None else 0
mil('reverse',{'x':x},lambda x:mb.reverse(x=x,axes=[0,2]),x[::-1,:,::-1]); e=x.copy(); e[0,:2]=x[0,:2][::-1]; e[1]=x[1][::-1]; mil('revseq',{'x':x},lambda x:mb.reverse_sequence(x=x,lengths=[2,3],seq_axis=1,batch_axis=0),e)
mil('sbi',{'x':im},lambda x:mb.slice_by_index(x=x,begin=[0,-1,1,3],end=[2,0,8,0],stride=[1,-2,3,1],begin_mask=[True,False,False,False],end_mask=[False,False,True,False],squeeze_mask=[False,False,False,True]),im[:,-1:0:-2,1::3,3]); mil('sbs',{'x':im},lambda x:mb.slice_by_size(x=x,begin=[0,1,2,0],size=[-1,3,4,2]),im[:,1:4,2:6,:2])
e=im.copy(); u=r(2,2,8,2); e[:,1:5:2,:,1:3]=u; mil('supd',{'x':im,'u':u},lambda x,u:mb.slice_update(x=x,update=u,begin=[0,1,0,1],end=[0,5,0,3],stride=[1,2,1,1],begin_mask=[True,False,True,False],end_mask=[True,False,True,False]),e,target=I18)
mil('transpose',{'x':im},lambda x:mb.transpose(x=x,perm=[2,0,-1,1]),im.transpose(2,0,3,1)); mil('sliding',{'x':r1},lambda x:mb.sliding_windows(x=x,axis=1,size=3,stride=2),np.stack([r1[:,i:i+3] for i in range(0,8,2)],1)) if (r1:=r(2,10,3)) is not None else 0
mil('select',{'x':x,'y':y},lambda x,y:mb.select(cond=mb.greater(x=x,y=y),a=x,b=y),np.maximum(x,y))
qd=np.clip(np.round(x/.05)+3,-128,127); mil('quant',{'x':x},lambda x:mb.dequantize(input=mb.quantize(input=x,zero_point=np.int8(3),scale=np.float32(.05),output_dtype='int8'),zero_point=np.int8(3),scale=np.float32(.05)),(qd-3)*.05)
# control flow
mil('cond',{'x':x},lambda x:mb.cond(pred=mb.greater(x=mb.reduce_sum(x=x,axes=[0,1,2],keep_dims=False),y=100.),_true_fn=lambda:mb.add(x=x,y=1.),_false_fn=lambda:mb.mul(x=x,y=3.)),x*3)
def loop(x):
    i,a=mb.while_loop(_cond=lambda i,a:mb.less(x=i,y=5),_body=lambda i,a:(mb.add(x=i,y=1),mb.add(x=mb.mul(x=a,y=.5),y=x)),loop_vars=(0,x)); return a
a=x
for _ in range(5): a=a*.5+x
mil('while',{'x':x},loop,a)
def lst(x):
    l=mb.make_list(init_length=3,dynamic_length=False,elem_shape=(4,),dtype='fp32')
    _,l=mb.while_loop(_cond=lambda i,l:mb.less(x=i,y=3),_body=lambda i,l:(mb.add(x=i,y=1),mb.list_write(ls=l,index=i,value=mb.reshape(x=mb.gather(x=x,indices=mb.expand_dims(x=i,axes=[0]),axis=0),shape=[4]))),loop_vars=(0,l)); return mb.list_gather(ls=l,indices=[2,0,1])
q=r(3,4); mil('list',{'x':q},lst,q[[2,0,1]])
mil('f16',{'x':im},lambda x:mb.conv(x=x,weight=w16,pad_type='same'),ox('Conv',[im,w16.astype(np.float16).astype(np.float32)],auto_pad='SAME_UPPER'),precision=ct.precision.FLOAT16) if (w16:=r(16,6,5,5)) is not None else 0
# compressed weights
import coremltools.optimize as cto
W=r(64,6,5,5)
def spec_expect(m,im): return m
def comp(name,cfg,fn,target=ct.target.iOS17):
    keep={}
    def after(m):
        m2=fn(m,cfg); d=cto.coreml.decompress_weights(m2); keep['m']=d; return m2
    # expected from the decompressed weight in the spec
    mil(name,{'x':im},lambda x:mb.conv(x=x,weight=W,pad_type='same'),[np.zeros((2,64,8,4))],target=target,after=after)
    try:
        p=keep['m']._mil_program; w=[o for o in p.functions['main'].operations if o.op_type=='conv'][0].weight.val.astype(np.float32)
        f=f'{OUT}/{name}/case.json'; c=json.load(open(f)); k=list(c['out'])[0]; c['out'][k]['data']=[float(v) for v in ox('Conv',[im,w],auto_pad='SAME_UPPER')[0].ravel()]; json.dump(c,open(f,'w'))
    except Exception as e: bad.append((name,repr(e)[:300]))
O=cto.coreml; C=lambda o:O.OptimizationConfig(global_config=o)
comp('c_lin8',C(O.OpLinearQuantizerConfig(mode='linear_symmetric')),O.linear_quantize_weights); comp('c_lin8a',C(O.OpLinearQuantizerConfig(mode='linear')),O.linear_quantize_weights)
for n in (1,2,4,6,8): comp(f'c_pal{n}',C(O.OpPalettizerConfig(mode='uniform',nbits=n)),O.palettize_weights)
comp('c_prune',C(O.OpMagnitudePrunerConfig(target_sparsity=.6)),O.prune_weights)
comp('c_lin4',C(O.OpLinearQuantizerConfig(mode='linear_symmetric',dtype='int4',granularity='per_block',block_size=2)),O.linear_quantize_weights,I18); comp('c_pal3',C(O.OpPalettizerConfig(mode='uniform',nbits=3,granularity='per_grouped_channel',group_size=16)),O.palettize_weights,I18); comp('c_prune18',C(O.OpMagnitudePrunerConfig(target_sparsity=.6)),O.prune_weights,I18)
comp('c_joint',None,lambda m,c:O.palettize_weights(O.prune_weights(m,C(O.OpMagnitudePrunerConfig(target_sparsity=.6))),C(O.OpPalettizerConfig(mode='uniform',nbits=4)),joint_compression=True),I18)
comp('c_joint2',None,lambda m,c:O.linear_quantize_weights(O.prune_weights(m,C(O.OpMagnitudePrunerConfig(target_sparsity=.6))),C(O.OpLinearQuantizerConfig(mode='linear_symmetric')),joint_compression=True),I18)
comp('c_vec',C(O.OpPalettizerConfig(mode='kmeans',nbits=4,cluster_dim=4)),O.palettize_weights,I18)
