function [CG,FuselageOutline] = getCG(obj)

if ~obj.Generated
    obj.generate;
end

[X,Y,Z] = obj.getGeometry;
[FuselageOutlineW,index] = max(2*Y);
Logical = repmat(index,size(X,1),1)==repmat([1:size(X,1)]',1,size(X,2));
FuselageOutlineX = sum(X.*Logical,1);
FuselageOutlineH = max(Z) - min(Z);
Outline = unique([FuselageOutlineX' FuselageOutlineW' FuselageOutlineH'],'rows');
[~,ia,~] = unique(Outline(:,1));
FuselageOutline = Outline(ia,:);

CGx = calcCG(FuselageOutline(:,1),pi*(FuselageOutline(:,2).*FuselageOutline(:,3)));
CGy = 0;
CGz = 0;

[CGx,CGy,CGz] = obj.rotate(CGx,CGy,CGz,obj.Orientation);
[CGx,CGy,CGz] = obj.translate(CGx,CGy,CGz,obj.Position);

CG = [CGx CGy CGz];

end