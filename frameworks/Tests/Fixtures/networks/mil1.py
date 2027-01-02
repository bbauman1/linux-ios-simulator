x=r(2,3,4); y=r(2,3,4); p=np.abs(x)+.1; i32=np.int32
E1=1e-45
un={'abs':np.abs,'acos':None,'ceil':np.ceil,'cos':np.cos,'cosh':np.cosh,'exp':np.exp,'exp2':np.exp2,'floor':np.floor,'round':np.round,'sign':np.sign,'sin':np.sin,'sinh':np.sinh,'square':np.square,'tan':np.tan,'tanh':np.tanh,'atan':np.arctan}
for k,f in un.items():
    if f: mil(k,{'x':x},lambda x,k=k:getattr(mb,k)(x=x),f(x))
t=np.tanh(x)*.9
for k,f in {'acos':np.arccos,'asin':np.arcsin,'atanh':np.arctanh}.items(): mil(k,{'x':t},lambda x,k=k:getattr(mb,k)(x=x),f(t))
mil('sqrt',{'x':p},lambda x:mb.sqrt(x=x),np.sqrt(p)); mil('rsqrt',{'x':p},lambda x:mb.rsqrt(x=x,epsilon=.01),1/np.sqrt(p+.01)); mil('log',{'x':p},lambda x:mb.log(x=x,epsilon=.1),np.log(p+.1)); mil('inverse',{'x':p},lambda x:mb.inverse(x=x,epsilon=.1),1/(p+.1))
mil('erf',{'x':x},lambda x:mb.erf(x=x),ox('Erf',[x]))
mil('sigmoid',{'x':x},lambda x:mb.sigmoid(x=x),1/(1+np.exp(-x))); mil('softplus',{'x':x},lambda x:mb.softplus(x=x),np.log1p(np.exp(x))); mil('softsign',{'x':x},lambda x:mb.softsign(x=x),x/(1+abs(x)))
mil('silu',{'x':x},lambda x:mb.silu(x=x),x/(1+np.exp(-x))); mil('relu6',{'x':x*5},lambda x:mb.relu6(x=x),np.clip(x*5,0,6)); mil('relu',{'x':x},lambda x:mb.relu(x=x),np.maximum(x,0))
mil('gelu',{'x':x},lambda x:mb.gelu(x=x),.5*x*(1+ox('Erf',[x/np.sqrt(2,dtype=np.float32)])[0])); mil('gelut',{'x':x},lambda x:mb.gelu(x=x,mode='TANH_APPROXIMATION'),.5*x*(1+np.tanh(np.sqrt(2/np.pi)*(x+.044715*x**3)))); mil('gelus',{'x':x},lambda x:mb.gelu(x=x,mode='SIGMOID_APPROXIMATION'),x/(1+np.exp(-1.702*x)))
mil('leaky',{'x':x},lambda x:mb.leaky_relu(x=x,alpha=.3),np.where(x>0,x,.3*x)); mil('elu',{'x':x},lambda x:mb.elu(x=x,alpha=1.3),np.where(x>0,x,1.3*(np.exp(x)-1))); mil('thrrelu',{'x':x},lambda x:mb.thresholded_relu(x=x,alpha=.5),np.where(x>=.5,x,0)); mil('clamped',{'x':x},lambda x:mb.clamped_relu(x=x,alpha=.4,beta=.8),np.where(x>0,np.minimum(x,.8),.4*x)); mil('lin_act',{'x':x},lambda x:mb.linear_activation(x=x,alpha=2.,beta=.5),2*x+.5); mil('scaled_tanh',{'x':x},lambda x:mb.scaled_tanh(x=x,alpha=2.,beta=.5),2*np.tanh(.5*x)); mil('hardsig',{'x':x},lambda x:mb.sigmoid_hard(x=x,alpha=.3,beta=.4),np.clip(.3*x+.4,0,1))
a=np.array([.1,.2,.3],np.float32); mil('prelu',{'x':x},lambda x:mb.prelu(x=x,alpha=a),np.where(x>0,x,a[None,:,None]*x)); mil('splus_p',{'x':x},lambda x:mb.softplus_parametric(x=x,alpha=a,beta=a+1),a[None,:,None]*np.log1p(np.exp((a+1)[None,:,None]*x)))
mil('softmax',{'x':x},lambda x:mb.softmax(x=x,axis=1),ox('Softmax',[x],axis=1)); mil('clip',{'x':x},lambda x:mb.clip(x=x,alpha=-.3,beta=.4),np.clip(x,-.3,.4)); mil('threshold',{'x':x},lambda x:mb.threshold(x=x,alpha=.2),np.maximum(x,.2))
bi={'add':np.add,'sub':np.subtract,'mul':np.multiply,'real_div':np.divide,'maximum':np.maximum,'minimum':np.minimum,'floor_div':np.floor_divide,'mod':np.mod}
yb=r(3,1)
for k,f in bi.items():
    mil(k,{'x':x,'y':y},lambda x,y,k=k:getattr(mb,k)(x=x,y=y),f(x,y)); mil(k+'_b',{'x':x,'y':yb},lambda x,y,k=k:getattr(mb,k)(x=x,y=y),f(x,yb))
mil('pow',{'x':p,'y':y},lambda x,y:mb.pow(x=x,y=y),np.power(p,y))
ia=R.randint(-9,9,(3,4)).astype(i32); ib=R.randint(1,4,(3,4)).astype(i32)
for k in ['floor_div','mod','add','mul']: mil('int_'+k,{'x':ia,'y':ib},lambda x,y,k=k:getattr(mb,k)(x=x,y=y),bi[k](ia,ib))
for k,f in {'equal':np.equal,'not_equal':np.not_equal,'less':np.less,'less_equal':np.less_equal,'greater':np.greater,'greater_equal':np.greater_equal}.items(): mil(k,{'x':ia,'y':ib},lambda x,y,k=k:mb.cast(x=getattr(mb,k)(x=x,y=y),dtype='fp32'),f(ia,ib))
for k,f in {'logical_and':np.logical_and,'logical_or':np.logical_or,'logical_xor':np.logical_xor}.items(): mil(k,{'x':ia,'y':ib},lambda x,y,k=k:mb.cast(x=mb.logical_not(x=getattr(mb,k)(x=mb.greater(x=x,y=0),y=mb.greater(x=y,y=2))),dtype='int32'),~f(ia>0,ib>2))
red={'reduce_sum':np.sum,'reduce_mean':np.mean,'reduce_prod':np.prod,'reduce_max':np.max,'reduce_min':np.min,'reduce_l1_norm':lambda x,axis,keepdims:np.sum(abs(x),axis=axis,keepdims=keepdims),'reduce_l2_norm':lambda x,axis,keepdims:np.sqrt(np.sum(x*x,axis=axis,keepdims=keepdims)),'reduce_sum_square':lambda x,axis,keepdims:np.sum(x*x,axis=axis,keepdims=keepdims),'reduce_log_sum':lambda x,axis,keepdims:np.log(np.sum(x,axis=axis,keepdims=keepdims)),'reduce_log_sum_exp':lambda x,axis,keepdims:np.log(np.sum(np.exp(x),axis=axis,keepdims=keepdims))}
for k,f in red.items():
    for ax,kd in (((1,),True),((0,2),False),((-1,),False)): mil(f'{k}_{len(ax)}{ax[0]}',{'x':p},lambda x,k=k:getattr(mb,k)(x=x,axes=ax,keep_dims=kd),f(p,axis=ax,keepdims=kd))
mil('argmax',{'x':x},lambda x:mb.reduce_argmax(x=x,axis=1),np.argmax(x,1)); mil('argmin',{'x':x},lambda x:mb.reduce_argmin(x=x,axis=-1,keep_dims=True),np.argmin(x,-1)[...,None])
