function [AreaDist,GeometryInt,IntCoord]=ADVerticalTail(obj)
% Inputs
sections=obj.Controller.getSetting('AreaDistributionSections');
VerTail = obj.Aircraft.findPart('VerticalTail',true);

% Initialize variables according to number of vertical tails
AreaDist=cell(length(VerTail),2);
IntCoord=cell(length(VerTail),2);
Left=cell(length(VerTail),2);
Right=cell(length(VerTail),2);
AreaR=cell(length(VerTail),1);
AreaL=cell(length(VerTail),1);
GeometryInt=cell(length(VerTail),2);

if ~isempty(VerTail)
    for i=1:length(VerTail)
        
        [AD,xs] = obj.ADnew(VerTail{i});
        AreaDist{i,2}='Vertical Tail';
        AreaDist{i,1}.x = xs;
        AreaDist{i,1}.S = AD;
        GeometryInt = [];
        IntCoord = [];
        continue
    
        if length(VerTail)==1
            % Only one vertical tail
            % Obtain location's geometry
            MainPart = obj.Aircraft.findPart(removeSpaces(VerTail.Location));
            % Separate surface
            [LeftMP,RightMP] = obj.SeparateFilterSurface(MainPart);
            [Left{i},Right{i}] = obj.SeparateFilterSurface(VerTail);
            %             if strcmp(VerTail.Location,'Fuselage')
            % Calculate intersections
            Left{i}=obj.CalculateIntersection(LeftMP,Left{i},obj); Right{i}=obj.CalculateIntersection(RightMP,Right{i},obj);
            %             end
            % Create output variables
            xmin=min([min(min(Right{i}.X)) min(min(Left{i}.X))]);
            xmax=max([max(max(Right{i}.X)) max(max(Left{i}.X))]);
            [AreaR{i}.i_array,AreaR{i}.Area]=obj.AreaDistribution(permute(Right{i}.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
            [AreaL{i}.i_array,AreaL{i}.Area]=obj.AreaDistribution(permute(Left{i}.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
        elseif length(VerTail)>1
            % More than one vertical tails
            % Obtain location's geometry
            MainPart = obj.Aircraft.findPart(VerTail{i}.Location);
            % Separate surface
            [LeftMP,RightMP] = obj.SeparateFilterSurface(MainPart);
            [Left{i},Right{i}] = obj.SeparateFilterSurface(VerTail{i});
            if VerTail{i}.Position(2)==0
                % Vertical tail i at the center
                %                 if strcmp(VerTail{i}.Location,'Fuselage')
                % Calculate intersections
                Left{i}=obj.CalculateIntersection(LeftMP,Left{i},obj); Right{i}=obj.CalculateIntersection(RightMP,Right{i},obj);
                %                 end
                % Calculate area distribution
                xmin=min([min(min(Right{i}.X)) min(min(Left{i}.X))]);
                xmax=max([max(max(Right{i}.X)) max(max(Left{i}.X))]);
                [AreaR{i}.i_array,AreaR{i}.Area]=obj.AreaDistribution(permute(Right{i}.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
                [AreaL{i}.i_array,AreaL{i}.Area]=obj.AreaDistribution(permute(Left{i}.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
            elseif VerTail{i}.Position(2)>0
                % Vertical tail i at the right
                %                 if strcmp(VerTail{i}.Location,'Fuselage')
                % Calculate intersections
                Right{i}=obj.CalculateIntersection(RightMP,Right{i},obj);
                %                 end
                % Calculate area distribution
                xmin=min(min(Right{i}.X));
                xmax=max(max(Right{i}.X));
                [AreaR{i}.i_array,AreaR{i}.Area]=obj.AreaDistribution(permute(Right{i}.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
                AreaL{i}.i_array=AreaR{i}.i_array;
                AreaL{i}.Area=AreaR{i}.Area*0;
            elseif VerTail{i}.Position(2)<0
                % Vertical tail i at the left
                %                 if strcmp(VerTail{i}.Location,'Fuselage')
                % Calculate intersections
                Left{i}=obj.CalculateIntersection(LeftMP,Left{i},obj);
                %                 end
                % Calculate area distribution
                xmin=min(min(Left{i}.X));
                xmax=max(max(Left{i}.X));
                [AreaL{i}.i_array,AreaL{i}.Area]=obj.AreaDistribution(permute(Left{i}.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
                AreaR{i}.i_array=AreaL{i}.i_array;
                AreaR{i}.Area=AreaL{i}.Area*0;
            end
        end
        % Create output variables
        IntCoord{i,1}=AreaL{i}.i_array; IntCoord{i,2}=AreaR{i}.i_array; IntCoord{i,3}='Vertical Tail';
        AreaDist{i,2}='Vertical Tail';
        AreaDist{i,1}.x=linspace(xmin,xmax,sections);
        AreaDist{i,1}.S=AreaR{i}.Area+AreaL{i}.Area;
        GeometryInt{i,1}=Left{i}; GeometryInt{i,2}=Right{i};
    end
else
    % Create empty output variables
    IntCoord{1,1}=[]; IntCoord{1,2}=[]; IntCoord{1,3}='Vertical Tail';
    AreaDist{1,2}='Vertical Tail';
    AreaDist{1,1}.x=[];
    AreaDist{1,1}.S=[];
    emptyGeometryInt.X=[];
    emptyGeometryInt.Y=[];
    emptyGeometryInt.Z=[];
    emptyGeometryInt.XYZ=[];
    GeometryInt{1}=emptyGeometryInt; GeometryInt{2}=emptyGeometryInt;
end
end