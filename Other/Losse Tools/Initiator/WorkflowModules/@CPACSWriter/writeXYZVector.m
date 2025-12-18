function writeXYZVector(h,xpath,name,x,y,z)
%WRITEXYZVECTOR

tixiCreateElement(h,xpath,name);
xpath = [xpath '/' name];
tixiAddDoubleElement(h,xpath,'x',x,'%g');
tixiAddDoubleElement(h,xpath,'y',y,'%g');
tixiAddDoubleElement(h,xpath,'z',z,'%g');

end

