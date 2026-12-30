"""Kinds of pixels for vimage.py and vimage_more.py"""
# suffix: component, channels, type of a colour as C passes it
K = {'Planar8': ('Byte', 1, 'Pixel_8'), 'PlanarF': ('Single', 1, 'Pixel_F'), 'ARGB8888': ('Byte', 4, 'UInt8'), 'ARGBFFFF': ('Single', 4, 'Float'), 'ARGB16U': ('Word', 4, 'UInt16'), 'ARGB16S': ('Signed', 4, 'Int16'), 'ARGB16F': ('Half', 4, 'UInt16'),
     'Planar16F': ('Half', 1, 'UInt16'), 'Planar16S': ('Signed', 1, 'Int16'), 'Planar16U': ('Word', 1, 'UInt16'), 'CbCr8': ('Byte', 2, 'UInt8'), 'CbCr16U': ('Word', 2, 'UInt16'), 'CbCr16S': ('Signed', 2, 'Int16'), 'CbCr16F': ('Half', 2, 'UInt16'), 'RGB888': ('Byte', 3, 'UInt8'), 'RGBFFF': ('Single', 3, 'Float')}
