function [AreaDist,GeometryInt,IntCoord]=ADHorizontalTail(obj)
% Inputs
sections=obj.Controller.getSetting('AreaDistributionSections');
HorTail = obj.Aircraft.findPart('HorizontalTail');
VerTail = obj.Aircraft.findPart('VerticalTail');

if ~isempty(HorTail)
    [AD,xs] = obj.ADnew(HorTail);
    AreaDist{1,2}='Horizontal Tail';
    AreaDist{1,1}.x = xs;
    AreaDist{1,1}.S = AD;
    GeometryInt = [];
    IntCoord = [];
    return

    % Separate surface
    [Left,Right] = obj.SeparateFilterSurface(HorTail);
    % Obtain location's geometry
    if strcmp(HorTail.Location,'Vertical Stabiliser') % if Vertical Stibilizer name is standarized to vertical tail this if statement can be avoided
        [LeftVT,RightVT] = obj.SeparateFilterSurface(VerTail);
        % Calculate intersections
        Left=obj.CalculateIntersection(LeftVT,Left,obj); Right=obj.CalculateIntersection(RightVT,Right,obj);
    else
        try
            MainSurface = obj.Aircraft.findPart(removeSpaces(HorTail.Location));
            [LeftMS,RightMS] = obj.SeparateFilterSurface(MainSurface);
            % Calculate intersections
            Left=obj.CalculateIntersection(LeftMS,Left,obj); Right=obj.CalculateIntersection(RightMS,Right,obj);
        catch
            obj.showMessage(strcat('Could not find Horizontal Tail location'));
        end
    end
    % Calculate area distribution
    xmin=min([min(min(Right.X)) min(min(Left.X))]);
    xmax=max([max(max(Right.X)) max(max(Left.X))]);
    [AreaR.i_array,AreaR.Area]=obj.AreaDistribution(permute(Right.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
    [AreaL.i_array,AreaL.Area]=obj.AreaDistribution(permute(Left.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
    % Create output variables
    IntCoord{1}=AreaL.i_array; IntCoord{2}=AreaR.i_array; IntCoord{3}='Horizontal Tail'; 
    AreaDist{1,2}='Horizontal Tail';
    AreaDist{1,1}.x=linspace(xmin,xmax,sections);
    AreaDist{1,1}.S=AreaR.Area+AreaL.Area;
    GeometryInt{1}=Left; GeometryInt{2}=Right;
else
    % Create empty output variables
    IntCoord{1}=[]; IntCoord{2}=[]; IntCoord{3}='Horizontal Tail'; 
    AreaDist{1,2}='Horizontal Tail';
    AreaDist{1,1}.x=[];
    AreaDist{1,1}.S=[];
    emptyGeometryInt.X=[];
    emptyGeometryInt.Y=[];
    emptyGeometryInt.Z=[];
    emptyGeometryInt.XYZ=[];
    GeometryInt{1}=emptyGeometryInt; GeometryInt{2}=emptyGeometryInt;
end
end