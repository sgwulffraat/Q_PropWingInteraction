function [AreaDist,GeometryInt,IntCoord]=ADEngines(obj)
% Inputs
sections=obj.Controller.getSetting('AreaDistributionSections');
Engines = obj.Aircraft.findPart('Engine');

% Initialize variables according to number of engines
AreaDist=cell(length(Engines),2);
IntCoord=cell(length(Engines),2);
Left=cell(length(Engines),2);
Right=cell(length(Engines),2);
AreaR=cell(length(Engines),1);
AreaL=cell(length(Engines),1);
GeometryInt=cell(length(Engines),2);
xmin=zeros(length(Engines),1);
xmax=zeros(length(Engines),1);

if ~isempty(Engines)
    for i=1:length(Engines)
        if any(strcmpi(Engines{i}.Type,{'TurboFan','BoostedTurboFan'}))
            [AD,xs] = obj.ADnew(Engines{i}.Nacelle);
        elseif any(strcmpi(Engines{i}.Type,{'TurboProp','ElectroProp','TurboGen'}))
            [AD,xs] = obj.ADnew(Engines{i}.Centerbody);
        elseif strcmpi(Engines{i}.Type,'DuctedFan')            
            [AD,xs] = obj.ADnew(Engines{i}.Nacelle);
        end
        AreaDist{i,2}='Engine';
        AreaDist{i,1}.x = xs;
        AreaDist{i,1}.S = AD;
        GeometryInt = [];
        IntCoord = [];
        continue
        
        [Left{i},Right{i}] = obj.SeparateFilterSurface(Engines{i});
        xmin(i)=min([min(min(Right{i}.X)) min(min(Left{i}.X))]);
        xmax(i)=max([max(max(Right{i}.X)) max(max(Left{i}.X))]);
        if and(~isempty(Right{i}.X),isempty(Left{i}.X))
            % Right nacelle
            % External nacelle
            [AreaR{i}.i_array,AreaR{i}.Area_o]=obj.AreaDistribution(permute(Right{i}.XYZ,[2 3 1]),linspace(xmin(i),xmax(i),sections),3);
            % Internal nacelle
            [~,AreaR{i}.Area_i]=obj.AreaDistribution(permute(Right{i}.XYZi,[2 3 1]),linspace(xmin(i),xmax(i),sections),3);
            AreaL{i}.i_array=[NaN NaN NaN];
            AreaL{i}.Area=0;
            AreaR{i}.Area=AreaR{i}.Area_o-AreaR{i}.Area_i;
        elseif and(~isempty(Left{i}.X),isempty(Right{i}.X))
            % Left nacelle
            % External nacelle
            [AreaL{i}.i_array,AreaL{i}.Area_o]=obj.AreaDistribution(permute(Left{i}.XYZ,[2 3 1]),linspace(xmin(i),xmax(i),sections),3);
            % Internal nacelle
            [~,AreaL{i}.Area_i]=obj.AreaDistribution(permute(Left{i}.XYZi,[2 3 1]),linspace(xmin(i),xmax(i),sections),3);
            AreaR{i}.i_array=[NaN NaN NaN];
            AreaR{i}.Area=0;
            AreaL{i}.Area=AreaL{i}.Area_o-AreaL{i}.Area_i;
        elseif and(~isempty(Left{i}.X),~isempty(Right{i}.X))
            % Central nacelle
            % External nacelle
            [AreaL{i}.i_array,AreaL{i}.Area_o]=obj.AreaDistribution(permute(Left{i}.XYZ,[2 3 1]),linspace(xmin(i),xmax(i),sections),3);
            % Internal nacelle
            [~,AreaL{i}.Area_i]=obj.AreaDistribution(permute(Left{i}.XYZi,[2 3 1]),linspace(xmin(i),xmax(i),sections),3);
            AreaL{i}.Area=AreaL{i}.Area_o-AreaL{i}.Area_i;
            % External nacelle
            [AreaR{i}.i_array,AreaR{i}.Area_o]=obj.AreaDistribution(permute(Right{i}.XYZ,[2 3 1]),linspace(xmin(i),xmax(i),sections),3);
            % Internal nacelle
            [~,AreaR{i}.Area_i]=obj.AreaDistribution(permute(Right{i}.XYZi,[2 3 1]),linspace(xmin(i),xmax(i),sections),3);
            AreaR{i}.Area=AreaR{i}.Area_o-AreaR{i}.Area_i;
        end
        % Create output variables
        IntCoord{i,1}=AreaL{i}.i_array; IntCoord{i,2}=AreaR{i}.i_array; IntCoord{i,3}='Engine';
        AreaDist{i,2}='Engine';
        AreaDist{i,1}.x=linspace(xmin(i),xmax(i),sections);
        AreaDist{i,1}.S=AreaR{i}.Area+AreaL{i}.Area;
        GeometryInt{i,1}=Left{i}; GeometryInt{i,2}=Right{i};
        
        De=Engines{i}.Diameter;
        Detest=max(AreaDist{i,1}.S)/(De^2*pi/4);
    end
else
    % Create empty output variables
    IntCoord{1,1}=[]; IntCoord{1,2}=[]; IntCoord{1,3}='Engine';
    AreaDist{1,2}='Engine';
    AreaDist{1,1}.x=[];
    AreaDist{1,1}.S=[];
    emptyGeometryInt.X=[];
    emptyGeometryInt.Y=[];
    emptyGeometryInt.Z=[];
    emptyGeometryInt.XYZ=[];
    GeometryInt{1}=emptyGeometryInt; GeometryInt{2}=emptyGeometryInt;
end
end