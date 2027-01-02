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
# legacy
w=r(4,6,3,3); b=r(4); hw=lambda w:w.transpose(2,3,1,0)
def conv(**k): return lambda B:B.add_convolution('c',**{**dict(kernel_channels=6,output_channels=4,height=3,width=3,stride_height=1,stride_width=1,border_mode='valid',groups=1,W=hw(w),b=b,has_bias=True,input_name=A,output_name=Z),**k})
L=lambda a:np.asarray(a)[0]
nn('conv',{'x':im},conv(),L(ox('Conv',[I,w,b])[0]),False); nn('conv_s',{'x':im},conv(border_mode='same',stride_height=2,stride_width=2,dilation_factors=[1,1]),L(ox('Conv',[I,w,b],auto_pad='SAME_UPPER',strides=[2,2])[0]),False); nn('conv_p',{'x':im},conv(padding_top=1,padding_bottom=0,padding_left=2,padding_right=1,dilation_factors=[2,1]),L(ox('Conv',[I,w,b],pads=[1,2,0,1],dilations=[2,1])[0]),False)
wg=r(6,2,3,3); nn('conv_g',{'x':im},conv(kernel_channels=2,output_channels=6,groups=3,W=hw(wg),b=None,has_bias=False),L(ox('Conv',[I,wg],group=3)[0]),False)
wt=r(6,2,3,3); nn('deconv',{'x':im},lambda B:B.add_convolution('c',kernel_channels=6,output_channels=4,height=3,width=3,stride_height=2,stride_width=2,border_mode='valid',groups=2,W=wt.transpose(2,3,0,1),b=b,has_bias=True,is_deconv=True,input_name=A,output_name=Z),L(ox('ConvTranspose',[I,wt,b],strides=[2,2],group=2)[0]),False)
def pool(t,**k): return lambda B:B.add_pooling('p',**{**dict(height=3,width=2,stride_height=2,stride_width=2,layer_type=t,padding_type='VALID',input_name=A,output_name=Z),**k})
K=dict(kernel_shape=[3,2],strides=[2,2])
nn('maxp',{'x':im},pool('MAX'),L(ox('MaxPool',[I],**K)[0]),False); nn('avgp',{'x':im},pool('AVERAGE',padding_type='SAME',exclude_pad_area=True),L(ox('AveragePool',[I],auto_pad='SAME_UPPER',**K)[0]),False); nn('avgp1',{'x':im},pool('AVERAGE',padding_type='SAME',exclude_pad_area=False),L(ox('AveragePool',[I],auto_pad='SAME_UPPER',count_include_pad=1,**K)[0]),False); nn('l2p',{'x':im},pool('L2'),L(ox('LpPool',[I],p=2,**K)[0]),False)
nn('ceilp',{'x':im},pool('MAX',height=3,width=3,padding_type='INCLUDE_LAST_PIXEL',padding_top=1,padding_left=1),L(ox('MaxPool',[I],kernel_shape=[3,3],strides=[2,2],pads=[1,1,1,1],ceil_mode=1)[0]),False); nn('globp',{'x':im},pool('AVERAGE',is_global=True),im.mean((1,2)),False)
v6=r(6); W6=r(5,6); b5=r(5); nn('dense',{'x':v6},lambda B:B.add_inner_product('d',W6,b5,6,5,True,A,Z),W6@v6+b5,False)
g6=r(6); b6=r(6); m6=r(6); va=abs(r(6))+.1; nn('bn',{'x':im},lambda B:B.add_batchnorm('b',6,g6,b6,m6,va,A,Z,epsilon=1e-3),(im-m6[:,None,None])/np.sqrt(va+1e-3)[:,None,None]*g6[:,None,None]+b6[:,None,None],False); nn('bn_i',{'x':im},lambda B:B.add_batchnorm('b',6,g6,b6,None,None,A,Z,compute_mean_var=True,instance_normalization=True,epsilon=1e-3),L(ox('InstanceNormalization',[I,g6,b6],epsilon=1e-3)[0]),False)
for ac in (0,1):
    for nv in (0,1):
        ax=(0,1,2) if ac else (1,2); nn(f'mvn{ac}{nv}',{'x':im},lambda B:B.add_mvn('m',A,Z,across_channels=bool(ac),normalize_variance=bool(nv),epsilon=1e-3),(im-im.mean(ax,keepdims=True))/(np.sqrt(im.var(ax,keepdims=True)+1e-3) if nv else 1),False)
nn('l2n',{'x':im},lambda B:B.add_l2_normalize('l',A,Z,epsilon=1e-3),im/np.sqrt((im*im).sum()+1e-3),False); nn('sm',{'x':im},lambda B:B.add_softmax('s',A,Z),L(ox('Softmax',[I],axis=1)[0]),False); nn('lrn',{'x':im},lambda B:B.add_lrn('l',A,Z,alpha=.1,beta=.7,local_size=3,k=1.5),L(ox('LRN',[I],size=3,alpha=.1,beta=.7,bias=1.5)[0]),False)
nn('upn',{'x':im},lambda B:B.add_upsample('u',2,3,A,Z),im.repeat(2,1).repeat(3,2),False); nn('pad',{'x':im},lambda B:B.add_padding('p',1,2,0,3,.5,A,Z),np.pad(im,((0,0),(0,3),(1,2)),constant_values=.5),False) 
nn('crop',{'x':im},lambda B:B.add_crop('c',1,2,0,3,None,[A],Z),im[:,0:-3,1:-2],False)
nn('flat0',{'x':im},lambda B:B.add_flatten('f',0,A,Z),im.ravel(),False); nn('flat1',{'x':im},lambda B:B.add_flatten('f',1,A,Z),im.transpose(1,2,0).ravel(),False); nn('resh0',{'x':im},lambda B:B.add_reshape('f',A,Z,(8,6,9),0),im.reshape(8,6,9),False); nn('resh1',{'x':im},lambda B:B.add_reshape('f',A,Z,(8,6,9),1),im.transpose(1,2,0).reshape(6,9,8).transpose(2,0,1),False); nn('perm',{'x':im},lambda B:B.add_permute('f',(0,2,3,1),A,Z),im.transpose(1,2,0),False)
d2=r(8,3,2); ps=ox('DepthToSpace',[d2[None]],blocksize=2,mode='CRD')[0][0]; t=ox('DepthToSpace',[d2[None]],blocksize=2)[0][0]; nn('d2s',{'x':d2},lambda B:B.add_reorganize_data('r',A,Z,mode='DEPTH_TO_SPACE',block_size=2),t,False); nn('s2d',{'x':t},lambda B:B.add_reorganize_data('r',A,Z,mode='SPACE_TO_DEPTH',block_size=2),d2,False); nn('pshuf',{'x':d2},lambda B:B.add_reorganize_data('r',A,Z,mode='PIXEL_SHUFFLE',block_size=2),ps,False)
nn('slice',{'x':im},lambda B:B.add_slice('s',A,Z,'height',1,-2,2),im[:,1:-2:2],False); nn('scale',{'x':im},lambda B:B.add_scale('s',g6[:,None,None],b6[:,None,None],True,A,Z,shape_scale=[6,1,1],shape_bias=[6,1,1]),im*g6[:,None,None]+b6[:,None,None],False); nn('bias',{'x':im},lambda B:B.add_bias('s',b6[:,None,None],A,Z,shape_bias=[6,1,1]),im+b6[:,None,None],False)
im2=r(6,9,8)
for m,f in {'CONCAT':lambda a,b:np.concatenate([a,b]),'ADD':np.add,'MULTIPLY':np.multiply,'MAX':np.maximum,'MIN':np.minimum,'AVE':lambda a,b:(a+b)/2,'DOT':lambda a,b:(a*b).sum(0,keepdims=True),'COS':lambda a,b:(a*b).sum(0,keepdims=True)/np.sqrt((a*a).sum(0)*(b*b).sum(0))}.items(): nn('el_'+m,{'x':im,'y':im2},lambda B:B.add_elementwise('e',['x','y'],Z,m),f(im,im2),False)
for m,f in {'sum':np.sum,'avg':np.mean,'L2':lambda a,axis,keepdims:np.sqrt((a*a).sum(axis=axis,keepdims=keepdims)),'max':np.max,'logsum':lambda a,axis,keepdims:np.sum(np.log(a+1e-6),axis=axis,keepdims=keepdims)}.items():
    for ax,n in (('CHW',(0,1,2)),('HW',(1,2)),('C',(0,)),('W',(2,))): a=abs(im)+.1; nn(f'red_{m}_{ax}',{'x':a},lambda B:B.add_reduce('r',A,Z,ax,m),f(a,axis=n,keepdims=True),False)
u=abs(im)+.2
for m,f in {'sqrt':np.sqrt,'rsqrt':lambda a:1/np.sqrt(a+1e-6),'inverse':lambda a:1/(a+1e-6),'power':lambda a:a**1.7,'exp':np.exp,'log':np.log,'abs':abs,'threshold':lambda a:np.maximum(a,1.7)}.items(): nn('un_'+m,{'x':u},lambda B:B.add_unary('u',A,Z,m,alpha=1.7),f(u),False)
for nl,par,f in [('RELU',None,lambda a:np.maximum(a,0)),('SIGMOID',None,lambda a:1/(1+np.exp(-a))),('TANH',None,np.tanh),('SCALED_TANH',[2.,.5],lambda a:2*np.tanh(.5*a)),('SOFTPLUS',None,lambda a:np.log1p(np.exp(a))),('SOFTSIGN',None,lambda a:a/(1+abs(a))),('SIGMOID_HARD',[.3,.4],lambda a:np.clip(.3*a+.4,0,1)),('LEAKYRELU',[.3],lambda a:np.where(a>0,a,.3*a)),('ELU',1.3,lambda a:np.where(a>0,a,1.3*(np.exp(a)-1))),('THRESHOLDEDRELU',.5,lambda a:np.where(a>=.5,a,0)),('LINEAR',[2.,.5],lambda a:2*a+.5),('PRELU',abs(g6),lambda a:np.where(a>0,a,abs(g6)[:,None,None]*a)),('PARAMETRICSOFTPLUS',[abs(g6),abs(b6)],lambda a:abs(g6)[:,None,None]*np.log1p(np.exp(abs(b6)[:,None,None]*a)))]: nn('act_'+nl,{'x':im},lambda B:B.add_activation('a',nl,A,Z,par),f(im),False)
# recurrent, a sequence of vectors: old shape [Seq, Batch, C, 1, 1]
S=r(5,1,3,1,1); H=4; h0=np.zeros((1,H),np.float32); s3=S[:,:,:,0,0]
Wx=[r(H,3) for _ in range(4)]; Wr=[r(H,H) for _ in range(4)]; bb=[r(H) for _ in range(4)]; pe=[r(H) for _ in range(3)] # order i f o z (builder: W_h,W_x lists [i,f,o,z])
def lst(Wx,Wr,bb,pe=None,d='forward'):
    o=[0,2,1,3]; c=lambda a:np.concatenate([a[j] for j in o]); B=np.concatenate([c(bb),np.zeros(4*H,np.float32)]); P=None if pe is None else np.concatenate([pe[j] for j in (0,2,1)])[None]
    Y,h1,c1=ox('LSTM',[s3,c(Wx)[None],c(Wr)[None],B[None],None,h0[None],h0[None],P],n=3,hidden_size=H,direction=d); return Y[:,0],h1[0],c1[0]
def rec(name,f,want):
    d=f'{OUT}/{name}'; os.makedirs(d)
    try:
        b=NB([('x',D.Array(3))],[('o0',D.Array(H*(2 if 'bi' in name else 1)))]); f(b); s=b.spec; a=s.description.input[0].type.multiArrayType; del a.shape[:]; a.shape.extend([5,1,3,1,1]); q=s.description.output[0].type.multiArrayType; del q.shape[:]
        ct.utils.save_spec(s,d+'/m.mlmodel'); save(name,{'x':S},{'o0':want})
    except Exception as e: bad.append((name,repr(e)[:300])); shutil.rmtree(d,ignore_errors=True)
e5=lambda y:y[...,None,None]
rec('lstm',lambda B:B.add_unilstm('l',Wr,Wx,bb,H,3,['x'],['o0'],output_all=True),e5(lst(Wx,Wr,bb)[0])); rec('lstm_p',lambda B:B.add_unilstm('l',Wr,Wx,bb,H,3,['x'],['o0'],output_all=True,peep=pe,reverse_input=True),e5(lst(Wx,Wr,bb,pe,'reverse')[0])); rec('lstm_last',lambda B:B.add_unilstm('l',Wr,Wx,bb,H,3,['x'],['o0'],output_all=False),e5(lst(Wx,Wr,bb)[1][None])[0,0,:,0,0]) 
W2=[r(H,3) for _ in range(4)]; R2=[r(H,H) for _ in range(4)]; B2=[r(H) for _ in range(4)]
rec('lstm_bi',lambda B:B.add_bidirlstm('l',Wr,Wx,bb,R2,W2,B2,H,3,['x'],['o0'],output_all=True),e5(np.concatenate([lst(Wx,Wr,bb)[0],lst(W2,R2,B2,None,'reverse')[0]],-1)))
Y,h1=ox('GRU',[s3,np.concatenate(Wx[:3])[None],np.concatenate(Wr[:3])[None],np.concatenate(bb[:3]+[np.zeros(3*H,np.float32)])[None],None,h0[None]],n=2,hidden_size=H); rec('gru',lambda B:B.add_gru('g',Wr[:3],Wx[:3],bb[:3],H,3,['x'],['o0'],output_all=True,inner_activation='SIGMOID'),e5(Y[:,0]))
Y,h1=ox('RNN',[s3,Wx[0][None],Wr[0][None],np.concatenate([bb[0],0*bb[0]])[None],None,h0[None]],n=2,hidden_size=H); rec('rnn',lambda B:B.add_simple_rnn('g',Wr[0],Wx[0],bb[0],H,3,'TANH',['x'],['o0'],output_all=True),e5(Y[:,0]))
