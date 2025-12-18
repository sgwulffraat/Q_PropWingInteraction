function [CDw_fus,GeometryInt,AreaDist] = FuselageWaveDragTransonic(obj,M)
% Fuselage compresibility drag from Feagin - 1978 - Delta method - Figure 13
filepath=mfilename('fullpath');
filepath=strcat(filepath(1:end-25),'InputFiles');
load(fullfile(filepath,'DeltaMethod.mat'))

% S_b=0;  % Base area Correct this so it detects it automatically

fuselage = obj.Aircraft.findPart('Fuselage');
[x,y,z] = fuselage.getGeometry;
S_b = polyarea(y(:,end),z(:,end));

[AreaDistFus,GeometryIntFus,IntCoordFus]=obj.ADFuselage(obj);
[AreaDistHT,GeometryIntHT,IntCoordHT]=obj.ADHorizontalTail(obj);
[AreaDistVT,GeometryIntVT,IntCoordVT]=obj.ADVerticalTail(obj);
[AreaDistEng,GeometryIntEng,IntCoordEng]=obj.ADEngines(obj);
[AreaDistCan,GeometryIntCan,IntCoordCan]=obj.ADCanard(obj);
[AreaDistPE,GeometryEstPyl]=obj.ADPylonEst(obj);
[AreaDistFusFE]=obj.ADFuselageFairingEst(obj,AreaDistFus);
AreaDist=vertcat(AreaDistFus,AreaDistFusFE,AreaDistHT,AreaDistVT,AreaDistCan,AreaDistEng,AreaDistPE);
GeometryInt=vertcat(GeometryIntFus,GeometryIntHT,GeometryIntVT,GeometryIntEng,GeometryIntCan,GeometryEstPyl);
IntCoord=vertcat(IntCoordFus,IntCoordHT,IntCoordVT,IntCoordEng,IntCoordCan);
% Creates accumulated cross sectional area Sa
sections=obj.Controller.getSetting('AreaDistributionSections');


% Total length
xmax=max(cell2mat(arrayfun(@(i) max(AreaDist{i,1}.x),1:length(AreaDist),'UniformOutput',0)));
xmin=min(cell2mat(arrayfun(@(i) min(AreaDist{i,1}.x),1:length(AreaDist),'UniformOutput',0)));
l=xmax;
clear GeometryInt
GeometryInt.lmax = l;

emptyAD=arrayfun(@(i) isempty(AreaDist{i,1}.x),1:length(AreaDist),'UniformOutput',1);
tempSa=zeros(1,sections);
for i=1:length(AreaDist)
    if ~emptyAD(i)
        % Total length x-range definition
        AreaDist{i,1}.xa=linspace(xmin,xmax,sections);
        
        % Cross sectional area respect to total length
        SiNaN=interp1(AreaDist{i,1}.x,AreaDist{i,1}.S,AreaDist{i,1}.xa,'pchip',NaN);
        Si=SiNaN;
        Si(isnan(Si))=0;
        g=gradient(Si,AreaDist{i,1}.xa);
        Si(and(g==0,isnan(SiNaN)))=NaN;
        % Accumulated cross sectional area
        tempSa=tempSa+interp1(AreaDist{i,1}.x,AreaDist{i,1}.S,AreaDist{i,1}.xa,'pchip',0);
        % Normalized variables
        AreaDist{i,1}.Si=Si/l^2;
        AreaDist{i,1}.Sa=tempSa/l^2;
        AreaDist{i,1}.xa=AreaDist{i,1}.xa/l;
        AreaDist{i,1}.x=AreaDist{i,1}.x/l;
        AreaDist{i,1}.S=AreaDist{i,1}.S/l^2;
    else
        AreaDist{i,1}.xa=[];
        AreaDist{i,1}.Sa=[];
        AreaDist{i,1}.Si=[];
    end
end

S_pi=max(tempSa);   % Maximum cross sectional area
    
AreaDistC=cell(1,2);
tempEnginesSa=zeros(1,sections);
tempEnginesSiL=false(1,sections);
tempEnginesSi=zeros(1,sections);
tempPylonsEstSa=zeros(1,sections);
tempPylonsEstSiL=false(1,sections);
tempPylonsEstSi=zeros(1,sections);
iA=1;
iE=1;
iP=1;

% Compressed AreaDist
for i=1:length(AreaDist)
    if ~emptyAD(i)
        if ~or(strcmp(AreaDist{i,2},'Engine'),strcmp(AreaDist{i,2},'Pylons Est'))
            AreaDistC{iA,1}.xa=AreaDist{i,1}.xa;
            AreaDistC{iA,1}.Sa= AreaDist{i,1}.Sa;
            AreaDistC{iA,1}.Si= AreaDist{i,1}.Si;
            AreaDistC{iA,2}= AreaDist{i,2};
            iA=iA+1;
        elseif strcmp(AreaDist{i,2},'Engine')
            if and(iE==1,iA>1)
                tempEnginesSa=AreaDistC{iA-1,1}.Sa;
            end
                
            tempEnginesSiL=or(~isnan(AreaDist{i,1}.Si),tempEnginesSiL);
            tempEnginesSi=nansum(cat(1,tempEnginesSi,AreaDist{i,1}.Si));
            tempEnginesSi(~tempEnginesSiL)=NaN;

            
            Si=AreaDist{i,1}.Si;
            Si(isnan(Si))=0;
            
            tempEnginesSa=Si+tempEnginesSa;
            if iE==size(AreaDistEng,1)
                AreaDistC{iA,1}.xa=AreaDist{i,1}.xa;
                AreaDistC{iA,1}.Sa= tempEnginesSa;
                AreaDistC{iA,1}.Si= tempEnginesSi;
                AreaDistC{iA,2}= AreaDist{i,2};
                iA=iA+1;
            end
            iE=iE+1;
        elseif strcmp(AreaDist{i,2},'Pylons Est')
            if iP==1
                tempPylonsEstSa=AreaDistC{iA-1,1}.Sa;
            end
            tempPylonsEstSiL=or(~isnan(AreaDist{i,1}.Si),tempPylonsEstSiL);
            tempPylonsEstSi=nansum(cat(1,tempPylonsEstSi,AreaDist{i,1}.Si));
            tempPylonsEstSi(~tempPylonsEstSiL)=NaN;
            
            
            Si=AreaDist{i,1}.Si;
            Si(isnan(Si))=0;
            tempPylonsEstSa=Si+tempPylonsEstSa;
            if iP==size(AreaDistPE,1)
                AreaDistC{iA,1}.xa=AreaDist{i,1}.xa;
                AreaDistC{iA,1}.Sa= tempPylonsEstSa;
                AreaDistC{iA,1}.Si= tempPylonsEstSi;
                AreaDistC{iA,2}= AreaDist{i,2};
                iA=iA+1;
            end
            iP=iP+1;
        end
    end
end

xq2=1+S_b/S_pi;
xq1=M;
xq3=interpn(DM13.x1,DM13.x2,DM13.x3,xq1,xq2,'linear',NaN);
xq3=xq3';
[~,imin]=min(xq3);
if imin>1
    xq3(1:imin-1)=0;
end
if strcmp(obj.Aircraft.Parts.Fuselage.Type,'Oval')
    try
        d=sqrt(max(AreaDistFus{1,1}.S)*4/pi);
    catch
        d=sqrt(obj.Aircraft.Parts.Fuselage.Diameter*obj.Aircraft.Parts.Fuselage.Height);
    end
else
    d=obj.Aircraft.Parts.Fuselage.Diameter;
end
CD_pi=xq3/(l/d)^2;

CDw=CD_pi; 

CDw_fus.M=M;
CDw_fus.CDw=CDw;
CDw_fus.S_pi=S_pi;

end