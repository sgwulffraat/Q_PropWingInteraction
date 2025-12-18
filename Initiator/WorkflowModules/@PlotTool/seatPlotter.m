function seatPlotter(obj,dim,pos,Class,figH)

padl = 0.5;
backh = 0.65;
backan = 20;
pos2pad = 0.0;

id = find(strcmpi(Class,[{'FC'},{'BC'},{'EC'}]));
colours = [{[0 1 1]},{[225 183 11]/255},{[1 0 0]}]; % cyan, dirty yellow, red
colour = colours{id};

for i = 1:length(pos)
    padx = [pos(i,1)+0.5*padl pos(i,1)-0.5*padl pos(i,1)-0.5*padl pos(i,1)+0.5*padl];
    pady = [pos(i,2)+0.5*dim(1) pos(i,2)+0.5*dim(1) pos(i,2)-0.5*dim(1) pos(i,2)-0.5*dim(1)];
    padz = ones(1,4).*pos(i,3)-pos2pad;
    
    backx = [padx(1) padx(1)+backh*tand(backan) padx(1)+backh*tand(backan) padx(1)];
    backy = pady;
    backz = [padz(1) padz(1)+backh padz(1)+backh padz(1)];
    
    obj.Controller.getFigure(figH);
    hold on
    fill3(padx,pady,padz,colour)
    fill3(backx,backy,backz,colour)
end