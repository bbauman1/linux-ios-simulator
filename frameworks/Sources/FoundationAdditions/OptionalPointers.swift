#if os(Linux)
import Foundation
import Glibc

// Apple's headers don't say whether these pointers can be missing, so Swift code passes optional ones, such as what fopen gives.
// Linux says that they can't be. A missing pointer stops the app here, where Apple's functions crash too. memcpy is in ObjectiveC.swift.
@_disfavoredOverload @discardableResult public func fclose(_ file: UnsafeMutablePointer<FILE>!) -> Int32 { Glibc.fclose(file!) }
@_disfavoredOverload @discardableResult public func pclose(_ file: UnsafeMutablePointer<FILE>!) -> Int32 { Glibc.pclose(file!) }
@_disfavoredOverload public func feof(_ file: UnsafeMutablePointer<FILE>!) -> Int32 { Glibc.feof(file!) }
@_disfavoredOverload public func ferror(_ file: UnsafeMutablePointer<FILE>!) -> Int32 { Glibc.ferror(file!) }
@_disfavoredOverload public func fileno(_ file: UnsafeMutablePointer<FILE>!) -> Int32 { Glibc.fileno(file!) }
@_disfavoredOverload @discardableResult public func fgetc(_ file: UnsafeMutablePointer<FILE>!) -> Int32 { Glibc.fgetc(file!) }
@_disfavoredOverload @discardableResult public func getc(_ file: UnsafeMutablePointer<FILE>!) -> Int32 { Glibc.getc(file!) }
@_disfavoredOverload public func rewind(_ file: UnsafeMutablePointer<FILE>!) { Glibc.rewind(file!) }
@_disfavoredOverload public func clearerr(_ file: UnsafeMutablePointer<FILE>!) { Glibc.clearerr(file!) }
@_disfavoredOverload public func ftell(_ file: UnsafeMutablePointer<FILE>!) -> Int { Glibc.ftell(file!) }
@_disfavoredOverload public func ftello(_ file: UnsafeMutablePointer<FILE>!) -> off_t { Glibc.ftello(file!) }
@_disfavoredOverload @discardableResult public func fseek(_ file: UnsafeMutablePointer<FILE>!, _ offset: Int, _ origin: Int32) -> Int32 { Glibc.fseek(file!, offset, origin) }
@_disfavoredOverload @discardableResult public func fseeko(_ file: UnsafeMutablePointer<FILE>!, _ offset: off_t, _ origin: Int32) -> Int32 { Glibc.fseeko(file!, offset, origin) }
/// Apple's offsets are Int64.
@_disfavoredOverload @discardableResult public func fseeko(_ file: UnsafeMutablePointer<FILE>!, _ offset: Int64, _ origin: Int32) -> Int32 { Glibc.fseeko(file!, off_t(offset), origin) }
@_disfavoredOverload @discardableResult public func fread(_ to: UnsafeMutableRawPointer!, _ size: Int, _ count: Int, _ file: UnsafeMutablePointer<FILE>!) -> Int { Glibc.fread(to!, size, count, file!) }
@_disfavoredOverload @discardableResult public func fwrite(_ from: UnsafeRawPointer!, _ size: Int, _ count: Int, _ file: UnsafeMutablePointer<FILE>!) -> Int { Glibc.fwrite(from!, size, count, file!) }
@_disfavoredOverload @discardableResult public func fgets(_ to: UnsafeMutablePointer<CChar>!, _ count: Int32, _ file: UnsafeMutablePointer<FILE>!) -> UnsafeMutablePointer<CChar>! { Glibc.fgets(to!, count, file!) }
@_disfavoredOverload @discardableResult public func fputs(_ text: UnsafePointer<CChar>!, _ file: UnsafeMutablePointer<FILE>!) -> Int32 { Glibc.fputs(text!, file!) }
@_disfavoredOverload @discardableResult public func fputc(_ character: Int32, _ file: UnsafeMutablePointer<FILE>!) -> Int32 { Glibc.fputc(character, file!) }
@_disfavoredOverload @discardableResult public func putc(_ character: Int32, _ file: UnsafeMutablePointer<FILE>!) -> Int32 { Glibc.putc(character, file!) }
@_disfavoredOverload @discardableResult public func ungetc(_ character: Int32, _ file: UnsafeMutablePointer<FILE>!) -> Int32 { Glibc.ungetc(character, file!) }
@_disfavoredOverload @discardableResult public func setvbuf(_ file: UnsafeMutablePointer<FILE>!, _ buffer: UnsafeMutablePointer<CChar>!, _ mode: Int32, _ size: Int) -> Int32 { Glibc.setvbuf(file!, buffer, mode, size) }
@_disfavoredOverload public func setbuf(_ file: UnsafeMutablePointer<FILE>!, _ buffer: UnsafeMutablePointer<CChar>!) { Glibc.setbuf(file!, buffer) }
@_disfavoredOverload @discardableResult public func getline(_ line: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>!, _ size: UnsafeMutablePointer<Int>!, _ file: UnsafeMutablePointer<FILE>!) -> Int { Glibc.getline(line, size, file!) }
@_disfavoredOverload @discardableResult public func closedir(_ folder: OpaquePointer!) -> Int32 { Glibc.closedir(folder!) }
@_disfavoredOverload public func readdir(_ folder: OpaquePointer!) -> UnsafeMutablePointer<dirent>! { Glibc.readdir(folder!) }
@_disfavoredOverload public func strlen(_ text: UnsafePointer<CChar>!) -> Int { Glibc.strlen(text!) }
@_disfavoredOverload public func strdup(_ text: UnsafePointer<CChar>!) -> UnsafeMutablePointer<CChar>! { Glibc.strdup(text!) }
@_disfavoredOverload public func atoi(_ text: UnsafePointer<CChar>!) -> Int32 { Glibc.atoi(text!) }
@_disfavoredOverload public func strcmp(_ text: UnsafePointer<CChar>!, _ other: UnsafePointer<CChar>!) -> Int32 { Glibc.strcmp(text!, other!) }
/// Names kept as bytes, such as the ones in a StaticString. C's own function takes them too, but the one above hides it.
@_disfavoredOverload public func strcmp(_ text: UnsafePointer<UInt8>, _ other: UnsafePointer<UInt8>) -> Int32 { Glibc.strcmp(text, other) }
@_disfavoredOverload public func strlen(_ text: UnsafePointer<UInt8>) -> Int { Glibc.strlen(text) }
@_disfavoredOverload public func access(_ path: UnsafePointer<CChar>!, _ mode: Int32) -> Int32 { Glibc.access(path!, mode) }
@_disfavoredOverload @discardableResult public func unlink(_ path: UnsafePointer<CChar>!) -> Int32 { Glibc.unlink(path!) }
@_disfavoredOverload @discardableResult public func memset(_ to: UnsafeMutableRawPointer!, _ value: Int32, _ count: Int) -> UnsafeMutableRawPointer! { to.map { Glibc.memset($0, value, count) } }
@_disfavoredOverload @discardableResult public func memmove(_ to: UnsafeMutableRawPointer!, _ from: UnsafeRawPointer!, _ count: Int) -> UnsafeMutableRawPointer! { count == 0 ? to : Glibc.memmove(to!, from!, count) }
@_disfavoredOverload public func memcmp(_ one: UnsafeRawPointer!, _ other: UnsafeRawPointer!, _ count: Int) -> Int32 { count == 0 ? 0 : Glibc.memcmp(one!, other!, count) }
@_disfavoredOverload public func memmem(_ big: UnsafeRawPointer!, _ length: Int, _ little: UnsafeRawPointer!, _ count: Int) -> UnsafeMutableRawPointer! {
  guard let big, length > 0 else { return nil }
  return Glibc.memmem(big, length, little ?? big, little == nil ? 0 : count)
}
/// Apple's hands the function a pointer that is never nil, which it isn't here either.
@_disfavoredOverload @discardableResult public func pthread_key_create(_ key: UnsafeMutablePointer<pthread_key_t>!, _ end: (@convention(c) (UnsafeMutableRawPointer) -> Void)?) -> Int32 {
  Glibc.pthread_key_create(key!, unsafeBitCast(end, to: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?.self))
}
#endif
