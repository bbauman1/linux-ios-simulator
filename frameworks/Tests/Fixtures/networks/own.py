"""Models that the tests use by hand: a memory, two functions, and pictures in and out."""
import numpy as np, os, shutil, sys, logging, warnings, json
warnings.filterwarnings('ignore'); logging.disable(logging.CRITICAL)
import coremltools as ct
from coremltools.converters.mil.mil import Builder as mb, types
OUT = sys.argv[1] + '/own'; shutil.rmtree(OUT, ignore_errors=True)
def save(name, m): os.makedirs(f'{OUT}/{name}'); m.save(f'{OUT}/{name}/m.mlpackage'); json.dump({'in': {}, 'out': {}}, open(f'{OUT}/{name}/case.json', 'w'))
def convert(p, target=ct.target.iOS18, **more): return ct.convert(p, source='milinternal', convert_to='mlprogram', minimum_deployment_target=target, skip_model_load=True, **more)

@mb.program(input_specs=[mb.TensorSpec((1, 3)), mb.StateTensorSpec((1, 3), dtype=types.fp16)], opset_version=ct.target.iOS18)
def adds(x, sum):
    now = mb.add(x=mb.read_state(input=sum), y=mb.cast(x=x, dtype='fp16')); return mb.cast(x=mb.coreml_update_state(state=sum, value=now), dtype='fp32', name='total')
save('memory', convert(adds, compute_precision=ct.precision.FLOAT32))

def times(k):
    @mb.program(input_specs=[mb.TensorSpec((4,))], opset_version=ct.target.iOS18)
    def f(x): return mb.mul(x=x, y=np.float32([k, k, k, 1]), name='y')
    return f
for k in (2, 3): shutil.rmtree(f'{sys.argv[1]}/times{k}.mlpackage', ignore_errors=True); convert(times(k), compute_precision=ct.precision.FLOAT32).save(f'{sys.argv[1]}/times{k}.mlpackage')
d = ct.utils.MultiFunctionDescriptor()
for k, n in ((2, 'twice'), (3, 'thrice')): d.add_function(f'{sys.argv[1]}/times{k}.mlpackage', src_function_name='main', target_function_name=n)
d.default_function_name = 'twice'; os.makedirs(OUT + '/functions'); ct.utils.save_multifunction(d, OUT + '/functions/m.mlpackage'); json.dump({'in': {}, 'out': {}}, open(OUT + '/functions/case.json', 'w'))

@mb.program(input_specs=[mb.TensorSpec((1, 3, 8, 8))], opset_version=ct.target.iOS16)
def main_color(picture): return mb.softmax(x=mb.mul(x=mb.reduce_mean(x=picture, axes=[2, 3]), y=8.0), axis=-1, name='odds')
save('color', convert(main_color, ct.target.iOS16, inputs=[ct.ImageType('picture', (1, 3, 8, 8), scale=1 / 255)], classifier_config=ct.ClassifierConfig(['red', 'green', 'blue'])))

@mb.program(input_specs=[mb.TensorSpec((1, 3, 4, 6))], opset_version=ct.target.iOS16)
def negative(picture): return mb.sub(x=255.0, y=picture, name='negative')
m = convert(negative, ct.target.iOS16, inputs=[ct.ImageType('picture', (1, 3, 4, 6))]); spec = m.get_spec(); made = spec.description.output[0].type.imageType
made.width, made.height, made.colorSpace = 6, 4, ct.proto.FeatureTypes_pb2.ImageFeatureType.RGB; save('negative', ct.models.MLModel(spec, weights_dir=m.weights_dir, skip_model_load=True))

@mb.program(input_specs=[mb.TensorSpec((1, 3, 8, 8))], opset_version=ct.target.iOS16)
def means(picture): return mb.reduce_mean(x=picture, axes=[2, 3], name='means')
save('means', convert(means, ct.target.iOS16, inputs=[ct.ImageType('picture', (1, 3, 8, 8))]))
