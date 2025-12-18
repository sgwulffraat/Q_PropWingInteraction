function writePointList(h,xpath,name,x,y,z)
%WRITEPOINTLIST

tixiCreateElement(h,xpath,name);
xpath = [xpath '/' name];
tixiAddFloatVector(h,xpath,'x',x,'%g');
tixiAddFloatVector(h,xpath,'y',y,'%g');
tixiAddFloatVector(h,xpath,'z',z,'%g');

end
