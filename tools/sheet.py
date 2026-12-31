"""Contact sheet of screenshots. python sheet.py out.jpg width cols files..."""
import sys; from PIL import Image
o,w,c=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); f=sys.argv[4:]; im=[Image.open(x).convert('RGB') for x in f]; im=[i.resize((w,int(i.height*w/i.width)),Image.LANCZOS) for i in im]; h=max(i.height for i in im)
s=Image.new('RGB',(w*c,h*((len(im)+c-1)//c)))
for k,i in enumerate(im): s.paste(i,((k%c)*w,(k//c)*h))
s.save(o,quality=88)
