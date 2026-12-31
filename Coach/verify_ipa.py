"""Check both device binaries directly, independent of host tool output."""
import plistlib
import struct
import sys
import zipfile

def require(ok, message):
    if not ok:
        raise ValueError(message)

with zipfile.ZipFile(sys.argv[1]) as ipa:
    names = ipa.namelist()
    require(ipa.testzip() is None and len(set(names)) == len(names), "Bad ZIP")
    require(not any('_CodeSignature/' in n or n.endswith('embedded.mobileprovision')
                    for n in names), "Unexpected signing files")
    root = 'Payload/Hod.app/'
    require(root+"panel.js" in names, "Missing panel")
    for folder, executable in [(root, 'Hod')]:
        info = plistlib.loads(ipa.read(folder+'Info.plist'))
        require(info['CFBundleExecutable'] == executable, 'Wrong CFBundleExecutable')
        data = ipa.read(folder+executable)
        magic, cpu, _, kind, count, size = struct.unpack_from('<6I', data)
        require((magic,cpu,kind) == (0xfeedfacf,0x100000c,2), 'Expected arm64 Mach-O executable')
        offset = 32
        require(count and offset+size <= len(data), 'Invalid load commands')
        for _ in range(count):
            cmd, length = struct.unpack_from('<II',data,offset)
            require(length >= 8 and cmd != 0x1d, 'Invalid command or LC_CODE_SIGNATURE present')
            offset += length
        require(offset == 32+size, 'Incorrect command size')
        print(folder+executable, 'arm64 unsigned OK')

