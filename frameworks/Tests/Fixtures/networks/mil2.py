i32=np.int32
im=r(2,6,9,8); w=r(4,6,3,3); b=r(4)
for n,at in {'valid':dict(),'strides':dict(strides=[2,1]),'custom':dict(pad_type='custom',pad=[1,0,2,1],dilations=[2,1]),'same':dict(pad_type='same',strides=[2,2]),'samel':dict(pad_type='same_lower',strides=[2,2])}.items():
    o=dict(strides=at.get('strides',[1,1]),dilations=at.get('dilations',[1,1])); p=at.get('pad_type')
    if p=='custom': q=at['pad']; o['pads']=[q[0],q[2],q[1],q[3]]
    elif p: o['auto_pad']='SAME_UPPER' if p=='same' else 'SAME_LOWER'
    mil('conv_'+n,{'x':im},lambda x:mb.conv(x=x,weight=w,bias=b,**at),ox('Conv',[im,w,b],**o))
wg=r(6,2,3,2); mil('conv_g',{'x':im},lambda x:mb.conv(x=x,weight=wg,groups=3),ox('Conv',[im,wg],group=3)); wd=r(6,1,3,3); mil('conv_dw',{'x':im},lambda x:mb.conv(x=x,weight=wd,groups=6,pad_type='same'),ox('Conv',[im,wd],group=6,auto_pad='SAME_UPPER'))
w1=r(6,6,1,1); mil('conv_11',{'x':im},lambda x:mb.conv(x=x,weight=w1),ox('Conv',[im,w1]))
s1=r(2,3,10); v1=r(5,3,4); mil('conv1d',{'x':s1},lambda x:mb.conv(x=x,weight=v1,strides=[2],pad_type='custom',pad=[1,2]),ox('Conv',[s1,v1],strides=[2],pads=[1,2]))
v=r(1,2,5,6,7); w3=r(3,2,3,2,2); mil('conv3d',{'x':v},lambda x:mb.conv(x=x,weight=w3,strides=[1,2,1],pad_type='same'),ox('Conv',[v,w3],strides=[1,2,1],auto_pad='SAME_UPPER'))
wt=r(6,2,3,3); bt=r(4)
mil('deconv',{'x':im},lambda x:mb.conv_transpose(x=x,weight=wt,bias=bt,strides=[2,2],groups=2),ox('ConvTranspose',[im,wt,bt],strides=[2,2],group=2))
mil('deconv_p',{'x':im},lambda x:mb.conv_transpose(x=x,weight=wt[:,:2],strides=[2,3],pad_type='custom',pad=[1,1,0,2],dilations=[1,2]),ox('ConvTranspose',[im,wt[:,:2]],strides=[2,3],pads=[1,0,1,2],dilations=[1,2]))
mil('deconv_o',{'x':im},lambda x:mb.conv_transpose(x=x,weight=wt,strides=[2,2],pad_type='custom',pad=[1,1,1,1],output_shape=[2,2,18,16]),ox('ConvTranspose',[im,wt],strides=[2,2],pads=[1,1,1,1],output_padding=[1,1]))
mil('deconv_same',{'x':im},lambda x:mb.conv_transpose(x=x,weight=wt,strides=[2,2],pad_type='same'),ox('ConvTranspose',[im,wt],strides=[2,2],auto_pad='SAME_UPPER',output_shape=[18,16]))
wt1=r(3,2,4); mil('deconv1d',{'x':s1},lambda x:mb.conv_transpose(x=x,weight=wt1,strides=[2]),ox('ConvTranspose',[s1,wt1],strides=[2]))
K=dict(kernel_shape=[3,2],strides=[2,2])
mil('maxpool',{'x':im},lambda x:mb.max_pool(x=x,kernel_sizes=[3,2],strides=[2,2],pad_type='custom',pad=[1,1,0,1]),ox('MaxPool',[im],pads=[1,0,1,1],**K))
mil('maxpool_ceil',{'x':im},lambda x:mb.max_pool(x=x,kernel_sizes=[3,3],strides=[2,2],pad_type='custom',pad=[1,1,1,1],ceil_mode=True),ox('MaxPool',[im],kernel_shape=[3,3],strides=[2,2],pads=[1,1,1,1],ceil_mode=1))
for e in (0,1): mil(f'avgpool{e}',{'x':im},lambda x:mb.avg_pool(x=x,kernel_sizes=[3,2],strides=[2,2],pad_type='custom',pad=[1,1,0,1],exclude_padding_from_average=bool(e)),ox('AveragePool',[im],pads=[1,0,1,1],count_include_pad=1-e,**K)); mil(f'avgpool_same{e}',{'x':im},lambda x:mb.avg_pool(x=x,kernel_sizes=[3,2],strides=[2,2],pad_type='same',exclude_padding_from_average=bool(e)),ox('AveragePool',[im],auto_pad='SAME_UPPER',count_include_pad=1-e,**K))
mil('l2pool',{'x':im},lambda x:mb.l2_pool(x=x,kernel_sizes=[3,2],strides=[2,2],pad_type='valid'),ox('LpPool',[im],p=2,**K)); mil('maxpool1d',{'x':s1},lambda x:mb.max_pool(x=x,kernel_sizes=[3],strides=[2],pad_type='valid'),ox('MaxPool',[s1],kernel_shape=[3],strides=[2])); mil('avgpool3d',{'x':v},lambda x:mb.avg_pool(x=x,kernel_sizes=[2,2,2],strides=[1,2,1],pad_type='valid'),ox('AveragePool',[v],kernel_shape=[2,2,2],strides=[1,2,1]))
A=r(2,1,4,5); B=r(3,5,6); mil('matmul',{'x':A,'y':B},lambda x,y:mb.matmul(x=x,y=y),A@B); mil('matmul_t',{'x':A,'y':B},lambda x,y:mb.matmul(x=mb.transpose(x=x,perm=[0,1,3,2]),y=y,transpose_x=True),A@B)
L=r(7,5); lb=r(7); mil('linear',{'x':A},lambda x:mb.linear(x=x,weight=L,bias=lb),A@L.T+lb)
e1=r(2,3,4,5); e2=r(2,5,4,6); mil('einsum',{'x':e1,'y':e2},lambda x,y:mb.einsum(values=(x,y),equation='nchw,nwhu->nchu'),np.einsum('nchw,nwhu->nchu',e1,e2)); e3=r(4,5,6); mil('einsum2',{'x':e1,'y':e3},lambda x,y:mb.einsum(values=(x,y),equation='abcd,cde->abce'),np.einsum('abcd,cde->abce',e1,e3))
m6=r(6); va=abs(r(6))+.1; g6=r(6); b6=r(6)
mil('bn',{'x':im},lambda x:mb.batch_norm(x=x,mean=m6,variance=va,gamma=g6,beta=b6,epsilon=1e-3),(im-m6[:,None,None])/np.sqrt(va+1e-3)[:,None,None]*g6[:,None,None]+b6[:,None,None])
mil('in',{'x':im},lambda x:mb.instance_norm(x=x,gamma=g6,beta=b6,epsilon=1e-3),ox('InstanceNormalization',[im,g6,b6],epsilon=1e-3))
g8=r(9,8); mil('ln',{'x':im},lambda x:mb.layer_norm(x=x,axes=[2,3],gamma=g8,beta=g8,epsilon=1e-3),ox('LayerNormalization',[im,g8,g8],axis=2,epsilon=1e-3))
d=im-im.mean(1,keepdims=True); mil('ln1',{'x':im},lambda x:mb.layer_norm(x=x,axes=[1],gamma=g6,epsilon=1e-3),d/np.sqrt((d*d).mean(1,keepdims=True)+1e-3)*g6[:,None,None])
mil('l2n',{'x':im},lambda x:mb.l2_norm(x=x,epsilon=.01),im/np.sqrt((im*im).sum((1,2,3),keepdims=True)+.01))
mil('lrn',{'x':im},lambda x:mb.local_response_norm(x=x,size=3,alpha=.1,beta=.7,k=1.5),ox('LRN',[im],size=3,alpha=.1,beta=.7,bias=1.5))
# sizes
def grid(n,o,mode):
    i=np.arange(o,dtype=np.float64)
    if mode in('STRICT_ALIGN_CORNERS','ALIGN_CORNERS'): g=i*(n-1)/(o-1)
    elif mode=='DEFAULT': g=i*((n-n/o)/(o-1))
    elif mode=='OFFSET_CORNERS': de=max(1,n-1)/o; g=.5*de+i*de
    else: g=i*n/o+.5*n/o-.5
    return np.clip(g,0,n-1)
def lin(x,gy,gx):
    y0=np.floor(gy).astype(int); x0=np.floor(gx).astype(int); y1=np.minimum(y0+1,x.shape[-2]-1); x1=np.minimum(x0+1,x.shape[-1]-1); fy=(gy-y0)[:,None]; fx=gx-x0
    return (x[...,y0,:][...,x0]*(1-fx)+x[...,y0,:][...,x1]*fx)*(1-fy)+(x[...,y1,:][...,x0]*(1-fx)+x[...,y1,:][...,x1]*fx)*fy
for M in ['STRICT_ALIGN_CORNERS','ALIGN_CORNERS','DEFAULT','OFFSET_CORNERS','UNALIGN_CORNERS']:
    mil('rb_'+M,{'x':im},lambda x:mb.resize_bilinear(x=x,target_size_height=5,target_size_width=13,sampling_mode=M),lin(im,grid(9,5,M),grid(8,13,M)))
mil('ub_f',{'x':im},lambda x:mb.upsample_bilinear(x=x,scale_factor_height=2,scale_factor_width=3,align_corners=False),lin(im,grid(9,18,'U'),grid(8,24,'U'))); mil('ub_t',{'x':im},lambda x:mb.upsample_bilinear(x=x,scale_factor_height=2,scale_factor_width=3,align_corners=True),lin(im,grid(9,18,'ALIGN_CORNERS'),grid(8,24,'ALIGN_CORNERS')))
mil('un',{'x':im},lambda x:mb.upsample_nearest_neighbor(x=x,scale_factor_height=2,scale_factor_width=3),im.repeat(2,2).repeat(3,3))
co=(R.rand(2,4,5,2)*2.6-1.3).astype(np.float32)
for mo in ('bilinear','nearest'):
    for pa in ('constant','border','reflection'):
        for ac in (0,1):
            if pa=='reflection' and ac==0: continue
            mil(f'rs_{mo}_{pa}{ac}',{'x':im,'c':co},lambda x,c:mb.resample(x=x,coordinates=c,sampling_mode=mo,padding_mode=pa,padding_value=0.,coordinates_mode='normalized_minus_one_to_one',align_corners=bool(ac)),ox('GridSample',[im,co],mode=mo,padding_mode={'constant':'zeros'}.get(pa,pa),align_corners=ac))
af=np.array([[.8,.1,.05,-.2,.9,.1]],np.float32); yy,xx=np.meshgrid(np.linspace(-1,1,6),np.linspace(-1,1,7),indexing='ij'); gr=np.stack([af[0,0]*xx+af[0,1]*yy+af[0,2],af[0,3]*xx+af[0,4]*yy+af[0,5]],-1)[None].repeat(2,0).astype(np.float32)
mil('affine',{'x':im},lambda x:mb.affine(x=x,transform_matrix=af,output_height=6,output_width=7,sampling_mode='bilinear',padding_mode='constant',padding_value=0.,coordinates_mode='normalized_minus_one_to_one',align_corners=True),ox('GridSample',[im,gr],mode='bilinear',padding_mode='zeros',align_corners=1))
bx=np.array([[1,1,5,6],[0,2,7,4]],np.float32); mil('cropr',{'x':im,'b':bx},lambda x,b:mb.crop_resize(x=x,boxes=b,box_indices=np.array([1,0],i32),target_height=4,target_width=3,sampling_mode='ALIGN_CORNERS'),np.stack([lin(im[i],np.linspace(q[0],q[2],4),np.linspace(q[1],q[3],3)) for i,q in zip([1,0],bx)]))
mil('crop',{'x':im},lambda x:mb.crop(x=x,crop_height=[1,2],crop_width=[0,3]),im[:,:,1:-2,:-3])
# attention
q=r(2,3,4,8); k=r(2,3,5,8); vv=r(2,3,5,6); ms=r(4,5)
def sm(z): z=np.exp(z-z.max(-1,keepdims=True)); return z/z.sum(-1,keepdims=True)
mil('sdpa',{'q':q,'k':k,'v':vv,'m':ms},lambda q,k,v,m:mb.scaled_dot_product_attention(query=q,key=k,value=v,attn_mask=m),sm(q@k.swapaxes(-1,-2)/np.sqrt(8)+ms)@vv,target=ct.target.iOS18)
mil('sdpab',{'q':q,'k':k,'v':vv,'m':ms},lambda q,k,v,m:mb.scaled_dot_product_attention(query=q,key=k,value=v,attn_mask=mb.greater(x=m,y=-.8)),sm(np.where(ms>-.8,q@k.swapaxes(-1,-2)/np.sqrt(8),-1e30))@vv,target=ct.target.iOS18)
# recurrent: onnx LSTM W order i o f c ; GRU z r h ; peephole i o f
S=r(5,2,3); H=4; h0=r(2,H); c0=r(2,H)
def W(n): return r(n*H,3),r(n*H,H),r(n*H)
wi,wh,bb=W(4); pe=r(3*H); wi2,wh2,bb2=W(4)
def pt(a,o): return np.concatenate([a[j*H:(j+1)*H] for j in o])
def lstm(wi,wh,bb,h,c,pe=None,d='forward'): # mil order i f o c -> onnx i o f c
    o=[0,2,1,3]; B=np.concatenate([pt(bb,o),np.zeros(4*H,np.float32)]); P=None if pe is None else pt(pe,[0,2,1])[None]
    Y,h1,c1=ox('LSTM',[S,pt(wi,o)[None],pt(wh,o)[None],B[None],None,h[None],c[None],P],n=3,hidden_size=H,direction=d); return Y[:,0],h1[0],c1[0]
for nm,pp,d in (('lstm',None,'forward'),('lstm_p',pe,'forward'),('lstm_r',None,'reverse')):
    mil(nm,{'x':S,'h':h0,'c':c0},lambda x,h,c:mb.lstm(x=x,initial_h=h,initial_c=c,weight_ih=wi,weight_hh=wh,bias=bb,direction=d,output_sequence=True,**({} if pp is None else {'peephole':pp})),list(lstm(wi,wh,bb,h0,c0,pp,d)))
f=lstm(wi,wh,bb,h0,c0); g=lstm(wi2,wh2,bb2,h0[::-1].copy(),c0,d='reverse'); cat=lambda a,b:np.concatenate([a,b],-1)
mil('lstm_b',{'x':S,'h':cat(h0,h0[::-1]),'c':cat(c0,c0)},lambda x,h,c:mb.lstm(x=x,initial_h=h,initial_c=c,weight_ih=wi,weight_hh=wh,bias=bb,weight_ih_back=wi2,weight_hh_back=wh2,bias_back=bb2,direction='bidirectional',output_sequence=True),[cat(a,b) for a,b in zip(f,g)])
wi,wh,bb=W(3) # mil r o z -> onnx z r h
for nm,d in (('gru','forward'),('gru_r','reverse')):
    o=[2,0,1]; Y,h1=ox('GRU',[S,pt(wi,o)[None],pt(wh,o)[None],np.concatenate([pt(bb,o),np.zeros(3*H,np.float32)])[None],None,h0[None]],n=2,hidden_size=H,direction=d)
    mil(nm,{'x':S,'h':h0},lambda x,h:mb.gru(x=x,initial_h=h,weight_ih=wi,weight_hh=wh,bias=bb,direction=d,output_sequence=True),[Y[:,0],h1[0]])
wi,wh,bb=W(1); Y,h1=ox('RNN',[S,wi[None],wh[None],np.concatenate([bb,0*bb])[None],None,h0[None]],n=2,hidden_size=H); mil('rnn',{'x':S,'h':h0},lambda x,h:mb.rnn(x=x,initial_h=h,weight_ih=wi,weight_hh=wh,bias=bb,output_sequence=True),[Y[:,0],h1[0]])
