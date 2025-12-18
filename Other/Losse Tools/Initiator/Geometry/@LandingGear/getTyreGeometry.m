function TyreStruct = getTyreGeometry(obj)
%GETTYREGEOMETRY Returns a structure containing geometry of all tyres
obj.getGeometry;

TyreStruct = obj.TyreGeometry;
for x = 1:size(TyreStruct,1)
    for y = 1:size(TyreStruct,2)
        [TyreStruct(x,y).X,TyreStruct(x,y).Y,TyreStruct(x,y).Z] = ...
            obj.rotate(TyreStruct(x,y).X,TyreStruct(x,y).Y,TyreStruct(x,y).Z,obj.Orientation);
        [TyreStruct(x,y).X,TyreStruct(x,y).Y,TyreStruct(x,y).Z] = ...
            obj.translate(TyreStruct(x,y).X,TyreStruct(x,y).Y,TyreStruct(x,y).Z,obj.Position);
    end
end
end

