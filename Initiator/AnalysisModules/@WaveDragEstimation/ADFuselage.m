function [AreaDist,GeometryInt,IntCoord]=ADFuselage(obj)
sections=obj.Controller.getSetting('AreaDistributionSections');
Fuselage=obj.Aircraft.findPart('Fuselage');
if ~isempty(Fuselage)
    [AD,xs] = obj.ADnew(Fuselage);
    AreaDist{1,2}='Fuselage';
    AreaDist{1,1}.x = xs;
    AreaDist{1,1}.S = AD;
    GeometryInt = [];
    IntCoord = [];
    return

    [Left,Right] =obj.SeparateFilterSurface(Fuselage);
    xmin=min([min(min(Right.X)) min(min(Left.X))]);
    xmax=max([max(max(Right.X)) max(max(Left.X))]);
    [AreaR.i_array,AreaR.Area]=obj.AreaDistribution(permute(Right.XYZ,[2 3 1]),linspace(xmin,xmax,sections),1);
    [AreaL.i_array,AreaL.Area]=obj.AreaDistribution(permute(Left.XYZ,[2 3 1]),linspace(xmin,xmax,sections),1);

    IntCoord{1}=AreaL.i_array; IntCoord{2}=AreaR.i_array; IntCoord{3}='Fuselage'; 
    AreaDist{1,2}='Fuselage';
    AreaDist{1,1}.x=linspace(xmin,xmax,sections);
    AreaDist{1,1}.S=AreaR.Area+AreaL.Area;
    GeometryInt{1}=Left; GeometryInt{2}=Right;
else
    IntCoord{1}=[]; IntCoord{2}=[]; IntCoord{3}='Fuselage'; 
    AreaDist{1,2}='Fuselage';
    AreaDist{1,1}.x=[];
    AreaDist{1,1}.S=[];
    emptyGeometryInt.X=[];
    emptyGeometryInt.Y=[];
    emptyGeometryInt.Z=[];
    emptyGeometryInt.XYZ=[];
    GeometryInt{1}=emptyGeometryInt; GeometryInt{2}=emptyGeometryInt;
end
end