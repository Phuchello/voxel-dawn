weapons.push(
 ['tome','Lantern Codex','A palm-sized open midnight atlas, ivory pages, brass sunrise clasp, one coral ribbon and blank page planes.','warm coral',920,680],
 ['disc','Briar Crescent','An asymmetrical teal crescent with a wrapped center grip, brass leading tip and a single amber trailing notch.','turquoise',640,340])
const paths={
 staff:['hạt đầu trượng','Hold the seed steady as the free hand traces one small circle|Keep the glow out of this layer and ease the palm back to the loop seam','Fold palm inward|Lower crown safely|Rest without casting'],
 bow:['bệ tì tên','Stay at full draw with a slight elbow adjustment|Return to full draw without releasing','Ease tension slowly with fingers still on string|Lower the arrow with the string relaxed|Return to nocked ready without launch'],
 tome:['mép trang sách','Keep palms under the book, left page lifts slightly|Page settles, sustain beam direction without moving origin','Close pages partway and stop channel|Ribbon drops|Return to quiet open book'],
 disc:['tâm đĩa','Empty throwing hand follows flight with eyes|Wait with open palm for catch, disc stays absent','Lower empty hand after a missed return|Relax shoulders|Wait empty until visual ownership resets']
}
ranged.tome={origin:'outer page edge',pose:'Cradle an open book below the chin, spine level. Aim from its outer page edge. Separate the continuous beam from the character.',events:{
 equip:['Mở sách','Raise closed book|Open cover|Fan pages|Level pages'],
 fire:['Mở luồng phép','Brace book|Tilt pages toward aim|Begin channel at page edge|Settle into sustain'],
 reload:['Lật trang','Thumb lifts page|Page peaks|Page crosses spine|Page lands flat'],
 empty:['Cạn năng lượng','Pages droop|Close book softly|Rest'],
 flash:['Mở tia','Small diamond|Split two gold corners|Steady beam root'],
 smoke:['Đuôi tia','Thin segmented ray|Contract toward origin|Fade to one mote']}}
ranged.disc={origin:'disc center',pose:'One throwing arm. Show the crescent only during hand contact. While away leave the hand visibly empty. The flight arc and world disc are separate.',events:{
 equip:['Cầm đĩa','Reach low|Bring crescent into view|Set wrist along aim'],
 fire:['Lấy đà → ném','Grip low|Draw arm back|Drive elbow forward|Release, open fingers and remove crescent from hand|Follow through empty|Track the flight empty'],
 reload:['Bắt lại','Open empty palm|Brace empty wrist|Catch exactly one crescent at grip|Absorb into elbow|Return to ready'],
 empty:['Đang bay','Empty fingers open|Track the returning crescent offscreen|Wait empty'],
 flash:['Vệt rời tay','Short hooked line|Crescent wind arc|Two flecks'],
 smoke:['Vệt trở về','Trailing curved stroke|Break arc in two|Thin to a dot']}}
add('fight','hold','Giữ trạng thái',400,'Steady ready stance|Small breath, return to start','Không phát thêm đòn khi lặp.')
add('fight','cancel','Hủy động tác',210,'Interrupt action|Lower hands|Return to ready without attacking','Hủy trước khi phát. Không tạo hiệu ứng va chạm.')
for(const [key,[origin,hold,cancel]] of Object.entries(paths)){
 const r=ranged[key]
 r.events.hold=[{staff:'Giữ phép',bow:'Giữ căng dây',tome:'Duy trì tia',disc:'Chờ đĩa về'}[key],hold]
 r.events.cancel=[key==='disc'?'Mất đĩa giữa đường':'Ngắt / hủy',cancel]
 r.check='Điểm phát thử nghiệm · '+origin+'. Tách VFX riêng. Kiểm tra ngắt, đổi đồ và mất mục tiêu.'
}
const marks={staff:5,bow:6,tome:3,disc:4}
