function AreaDist=ADPylonEst(obj)
% Includes the pylon's area distribution estimation

% Inputs
sections=obj.Controller.getSetting('AreaDistributionSections');
Engines = obj.Aircraft.findPart('Engine');
MainWing = obj.Aircraft.findPart('MainWing');

% Initialize variables according to number of engines
AreaDist=cell(length(Engines),2);
xmin=zeros(length(Engines),1);
xmax=zeros(length(Engines),1);

% Conditions for conventional and Prandtl plane
if strcmp(MainWing.Type,'MainWing')
    Wing=MainWing;
elseif strcmp(MainWing.Type,'BoxWing')
    Wing=MainWing.FrontWing;
end


if ~isempty(Engines)
    Pylons=cell(length(Engines),1);
    VSE=0;
    for i=1:length(Engines)
        % Skip engines that are located in the vertival tail
        if strcmp(Engines{i}.Location,'Vertical Stabiliser')
            VSE=VSE+1;
        end
        % Estimate pylons of engines that are located in the main wing and
        % front wing (Prandtl plane)
        if or(strcmp(Engines{i}.Location,'Main Wing'),strcmp(Engines{i}.Location,'FrontWing'))
            [Pylons{i}.area,Pylons{i}.x]=pylon_est(obj,Engines{i},Wing,sections);
            % Create output variables
            AreaDist{i-VSE,1}.x=Pylons{i}.x;
            xmin(i)=min(Pylons{i}.x);
            xmax(i)=max(Pylons{i}.x);
            AreaDist{i-VSE,1}.x=linspace(xmin(i),xmax(i),sections);
            AreaDist{i-VSE,1}.S=interp1(Pylons{i}.x,Pylons{i}.area,AreaDist{i-VSE,1}.x,'spline',NaN);
            AreaDist{i-VSE,2}='Pylons Est';
        end
    end
else
    % Create empty output variables
    AreaDist{1,2}='Pylons Est';
    AreaDist{1,1}.x=[];
    AreaDist{1,1}.S=[];
end

% AreaDist=AreaDist{~isempty(AreaDist)};
AreaDist( all(cellfun(@isempty,AreaDist),2), : )=[];
save('PylonsEst.mat','AreaDist')
end

function [area,x]=pylon_est(obj,Engines,MainWings,sections)
%Inputs
Le_limit=obj.Controller.getSetting('EngineLengthPylonMaxLength');
E=Engines.Position;
Le=Engines.Length;
De=Engines.Diameter;
spanFraction = abs(E(2))/(MainWings.Span/2);
LEw = getPosOnLeadingEdge(MainWings,spanFraction);
TEw = getPosOnTrailingEdge(MainWings,spanFraction);

% Estimates dimensional properties of the pylon based on the engine's
% length
% p -> Pylon
% e -> Engine
% w -> Wing
% L -> Length
% D -> Diameter
% LE/TE -> Leading/Trailing edge 
% c -> Chord (ie: pylon's profile)
% t -> Thickness

cw=abs(TEw(1)-LEw(1));
if cw<=Le_limit*Le
    cp=cw;
else
    cp=Le_limit*Le;
end

LEpw(1)=LEw(1);
LEpe(1)=E(1);

LEpw(2)=abs(E(2));
LEpe(2)=abs(E(2));

LEpw(3)=LEw(3);
LEpe(3)=E(3)+De/2;

TEpw(1)=LEw(1)+cp;
TEpe(1)=E(1)+cp;

TEpw(2)=abs(E(2));
TEpe(2)=abs(E(2));

TEpw(3)=LEw(3);
TEpe(3)=E(3)+De/2;

dzdx=(LEpe(3)-LEpw(3))/(LEpe(1)-LEpw(1));

% Create airfoils
AFw=Airfoil(obj.Controller,obj.Controller.getSetting('PylonEstimationAirfoil'));
AFe=Airfoil(obj.Controller,obj.Controller.getSetting('PylonEstimationAirfoil'));
AFw.Chord=TEpw(1)-LEpw(1);
AFw.Position = LEpw;
AFw_shared = AFw.formatAirfoil;
AFe.Chord=TEpe(1)-LEpe(1);
AFe.Position = LEpe;
AFe_shared = AFe.formatAirfoil;

% % Separates upper and lower surfaces
% ind = find(AFX == min(AFX),1);
% xq=linspace(0,1,sections);
% afoil.upper = interp1(AFX(1:ind),AFZ(1:ind),xq,'spline',0);
% afoil.lower = interp1(AFX(ind+1:end),AFZ(ind+1:end),xq,'spline',0);
% afoil.x=xq;
% 
% % Calculates thickness distribution
% tpw(:,1)=linspace(LEpw(1),TEpw(1),sections);
% tpw(:,2)=interp1(afoil.x,afoil.upper,xq,'spline',NaN)-...
%     interp1(afoil.x,afoil.lower,xq,'spline',NaN);
% 
% tpe(:,1)=linspace(LEpe(1),TEpe(1),sections);
% tpe(:,2)=interp1(afoil.x,afoil.upper,xq,'spline',NaN)-...
%     interp1(afoil.x,afoil.lower,xq,'spline',NaN);

% Extract thickness distribution
tpw = [AFw_shared(:,1), AFw_shared(:,4)];
tpe = [AFe_shared(:,1), AFe_shared(:,4)];

% Calculates pylon area distribution
x=linspace(min(LEpe(1),LEpw(1)),max(TEpe(1),TEpw(1)),sections);
area=arrayfun(@(i) pylonarea(i,LEpe,LEpw,TEpe,TEpw,dzdx,tpw,tpe),x); 
end

function A2=pylonarea(x,LEpe,LEpw,TEpe,TEpw,dzdx,tpw,tpe)
% Calculates pylon area distribution
% Check */pdf/PylonsEstimation.pdf
% A = A1 + A2 + A3
A=abs(trapz(tpe(:,1),tpe(:,2)*dzdx));

if and(LEpe(1)<=x,x<=TEpe(1))
    lim=and(tpe(:,1)>=x,tpe(:,1)<=TEpe(1));
    if sum(lim)>1
        A1=abs(trapz(tpe(lim,1),tpe(lim,2)*dzdx));
    else
        A1=0;
    end
else
    A1=0;
end

if and(LEpw(1)<=x,x<=TEpw(1))
    lim=and(tpw(:,1)>=LEpw(1),tpw(:,1)<=x);
    if sum(lim)>1
        A3=abs(trapz(tpe(lim,1),tpe(lim,2)*dzdx));
    else
        A3=0;
    end
else
    A3=0;
end

A2=A-A1-A3;
 
end