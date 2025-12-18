function [AreaDist,GeometryInt,IntCoord]=ADVerticalTail(obj)
sections=obj.Controller.getSetting('AreaDistributionSections');

Fuselage = obj.Aircraft.findPart('Fuselage');
VerTail = obj.Aircraft.findPart('VerticalTail');

[LeftFus,RightFus] = obj.SeparateFilterSurface(Fuselage);

AreaDist=cell(length(VerTail),2);
IntCoord=cell(length(VerTail),2);
Left=cell(length(VerTail),2);
Right=cell(length(VerTail),2);
AreaR=cell(length(VerTail),1);
AreaL=cell(length(VerTail),1);
GeometryInt=cell(length(VerTail),2);

if ~isempty(VerTail)
    for i=1:length(VerTail)
        if length(VerTail)==1
            [Left{i},Right{i}] = obj.SeparateFilterSurface(VerTail);
            if strcmp(VerTail.Location,'Fuselage')
                Right{i}=obj.CalculateIntersection(RightFus,Right{i},obj);
                Left{i}=obj.CalculateIntersection(LeftFus,Left{i},obj);
            end
            xmin=min([min(min(Right{i}.X)) min(min(Left{i}.X))]);
            xmax=max([max(max(Right{i}.X)) max(max(Left{i}.X))]);
            [AreaR{i}.i_array,AreaR{i}.Area]=obj.AreaDistribution(permute(Right{i}.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
            [AreaL{i}.i_array,AreaL{i}.Area]=obj.AreaDistribution(permute(Left{i}.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
            AreaDist{i,2}='Vertical Tail';
        elseif length(VerTail)>1
            [Left{i},Right{i}] = obj.SeparateFilterSurface(VerTail{i});
            if VerTail{i}.Position(2)==0
                if strcmp(VerTail{i}.Location,'Fuselage')
                    Right{i}=obj.CalculateIntersection(RightFus,Right{i},obj);
                    Left{i}=obj.CalculateIntersection(LeftFus,Left{i},obj);
                end
                xmin=min([min(min(Right{i}.X)) min(min(Left{i}.X))]);
                xmax=max([max(max(Right{i}.X)) max(max(Left{i}.X))]);
                [AreaR{i}.i_array,AreaR{i}.Area]=obj.AreaDistribution(permute(Right{i}.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
                [AreaL{i}.i_array,AreaL{i}.Area]=obj.AreaDistribution(permute(Left{i}.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
                AreaDist{i,2}='Vertical Tail';
            elseif VerTail{i}.Position(2)>0
                if strcmp(VerTail{i}.Location,'Fuselage')
                    Right{i}=obj.CalculateIntersection(RightFus,Right{i},obj);
                end
                xmin=min(min(Right{i}.X));
                xmax=max(max(Right{i}.X));
                [AreaR{i}.i_array,AreaR{i}.Area]=obj.AreaDistribution(permute(Right{i}.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
                AreaL{i}.i_array=AreaR{i}.i_array;
                AreaL{i}.Area=AreaR{i}.Area*0;
                AreaDist{i,2}='Vertical Tail';
                
            elseif VerTail{i}.Position(2)<0
                if strcmp(VerTail{i}.Location,'Fuselage')
                    Left{i}=obj.CalculateIntersection(LeftFus,Left{i},obj);
                end
                xmin=min(min(Left{i}.X));
                xmax=max(max(Left{i}.X));
                [AreaL{i}.i_array,AreaL{i}.Area]=obj.AreaDistribution(permute(Left{i}.XYZ,[2 3 1]),linspace(xmin,xmax,sections),2);
                AreaR{i}.i_array=AreaL{i}.i_array;
                AreaR{i}.Area=AreaL{i}.Area*0;
                AreaDist{i,2}='Vertical Tail';
            end
        end  
        IntCoord{i,1}=AreaL{i}.i_array; IntCoord{i,2}=AreaR{i}.i_array; IntCoord{i,3}='Vertical Tail';
        AreaDist{i,2}='Vertical Tail';
        AreaDist{i,1}.x=linspace(xmin,xmax,sections);
        AreaDist{i,1}.S=AreaR{i}.Area+AreaL{i}.Area;
        GeometryInt{i,1}=Left{i}; GeometryInt{i,2}=Right{i};
    end
else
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