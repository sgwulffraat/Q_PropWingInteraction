function [AreaDist,GeometryInt,IntCoord]=ADCanard(obj)
% Inputs
sections=obj.Controller.getSetting('AreaDistributionSections');
Canard = obj.Aircraft.findPart('Canard');

if ~isempty(Canard)
    % Separate surface
    [Left,Right] = obj.SeparateFilterSurface(Canard);
    % Obtain location's geometry
    % Calculate intersections
    try
        MainSurface = obj.Aircraft.findPart(removeSpaces(Canard.Location));
        [LeftMS,RightMS] = obj.SeparateFilterSurface(MainSurface);
        Left=obj.CalculateIntersection(LeftMS,Left,obj); Right=obj.CalculateIntersection(RightMS,Right,obj);
    catch
        obj.showMessage(strcat('Could not find Canard location'));
    end
    % Obtain area distribution
    xmin=min([min(min(Right.X)) min(min(Left.X))]);
    xmax=max([max(max(Right.X)) max(max(Left.X))]);
    [AreaR.i_array,AreaR.Area]=obj.AreaDistribution(permute(Right.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
    [AreaL.i_array,AreaL.Area]=obj.AreaDistribution(permute(Left.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
    % Create output variables
    IntCoord{1}=AreaL.i_array; IntCoord{2}=AreaR.i_array; IntCoord{3}='Canard'; 
    AreaDist{1,2}='Canard';
    AreaDist{1,1}.x=linspace(xmin,xmax,sections);
    AreaDist{1,1}.S=AreaR.Area+AreaL.Area;
    GeometryInt{1}=Left; GeometryInt{2}=Right;
else
    % Create empty output variables
    IntCoord{1}=[]; IntCoord{2}=[]; IntCoord{3}='Canard'; 
    AreaDist{1,2}='Canard';
    AreaDist{1,1}.x=[];
    AreaDist{1,1}.S=[];
    emptyGeometryInt.X=[];
    emptyGeometryInt.Y=[];
    emptyGeometryInt.Z=[];
    emptyGeometryInt.XYZ=[];
    GeometryInt{1}=emptyGeometryInt; GeometryInt{2}=emptyGeometryInt;
end
end