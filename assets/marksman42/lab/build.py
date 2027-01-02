"""Build private local QA copies. Run with a directory of unpacked v01 QA places and poses.png."""
from pathlib import Path
import sys, subprocess, itertools, xml.etree.ElementTree as ET
folder,atlas,dest=map(Path,sys.argv[1:])
dest.mkdir(parents=True,exist_ok=True)
rgba=subprocess.check_output(['convert',str(atlas),'-depth','8','rgba:-'])
assert len(rgba)==624*480*4
pixels=(int.from_bytes(rgba[i:i+4],'little') for i in range(0,len(rgba),4))
packed=''.join(f'{sum(1 for _ in rows):x}:{value:x};' for value,rows in itertools.groupby(pixels))
for name in ['Pixel','Boss']:
    original=folder/f'VD-{name}QA.rbxlx'
    xml=ET.parse(original)
    def get(parent,title):
        matches=[e for e in parent.iter('Item') if e.findtext("Properties/*[@name='Name']")==title]
        assert len(matches)==1,title
        return matches[0]
    def src(obj):
        return obj.find("Properties/*[@name='Source']")
    client=get(xml.getroot(),'Client')
    images=src(get(client,'StudioAtlasPreview'))
    assert images.text.count('return images')==1 and 'marksman-preview' not in images.text
    images.text=images.text.replace('return images',f'local ok,err=pcall(add,"marksman-preview",624,480,"{packed}")\nif not ok then warn(err) end\nreturn images')
    module=ET.SubElement(client,'Item',{'class':'ModuleScript','referent':str(max(int(x.attrib['referent']) for x in xml.iter('Item'))+1)})
    props=ET.SubElement(module,'Properties')
    ET.SubElement(props,'string',name='Name').text='MarksmanPreview'
    ET.SubElement(props,'ProtectedString',name='Source').text=Path(__file__).with_name('MarksmanPreview.luau').read_text()
    init=src(client)
    assert init.text.count('WeaponController.Init()')==1
    init.text=init.text.replace('WeaponController.Init()', 'require(script:WaitForChild("MarksmanPreview"))()\nWeaponController.Init()')
    target=dest/f'VD-Marksman-{name}.rbxlx'
    xml.write(target,encoding='utf-8',xml_declaration=False)
    print(target)
