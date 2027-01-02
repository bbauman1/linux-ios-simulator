im=r(2,6,8,4); w16=r(16,6,5,5)
exec(open('mil3.py').read().split('# compressed weights\n')[1].split("for n in (1,2")[0].split("comp('c_lin8'")[0])
mil('f16',{'x':im},lambda x:mb.conv(x=x,weight=w16,pad_type='same'),ox('Conv',[im,w16.astype(np.float16).astype(np.float32)],auto_pad='SAME_UPPER'),precision=ct.precision.FLOAT16,pipe=ct.PassPipeline.DEFAULT)
comp('c_vec',C(O.OpPalettizerConfig(mode='kmeans',nbits=4,cluster_dim=4)),O.palettize_weights,ct.target.iOS18)
