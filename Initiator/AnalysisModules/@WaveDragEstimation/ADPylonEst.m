function [AreaDist,GeomEst]=ADPylonEst(obj)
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
    for i=1:length(Engines)
        if ~isempty(Engines{i}.Pylon)
            [AD,xs] = obj.ADnew(Engines{i}.Pylon);
            AreaDist{i,2}='Pylon';
            AreaDist{i,1}.x = xs;
            AreaDist{i,1}.S = AD;
            GeomEst= [];
            IntCoord = [];
        else
            AreaDist = [];
            GeomEst= [];
            IntCoord = [];
            continue
        end
    end
    
    Pylons=cell(length(Engines),1);
    
    VSE=0;
    SizeGeomEst=0;
    for i=1:length(Engines)
        if any([strcmp(Engines{i}.Location,'Main Wing'),strcmp(Engines{i}.Location,'FrontWing'),strcmp(Engines{i}.Location,'Fuselage')])
            SizeGeomEst=SizeGeomEst+1;
        end
    end
    if SizeGeomEst>0
        GeomEst=cell(SizeGeomEst,2);
        for i=1:length(Engines)
            % Skip engines that are located in the vertival tail
            if strcmp(Engines{i}.Location,'Vertical Stabiliser')
                VSE=VSE+1;
            end
            % Estimate pylons of engines that are located in the main wing and
            % front wing (Prandtl plane)
            if any([strcmp(Engines{i}.Location,'Main Wing'),strcmp(Engines{i}.Location,'FrontWing'),strcmp(Engines{i}.Location,'Fuselage')])
                [Pylons{i}.area,Pylons{i}.x,GeomEstTemp]=pylon_est(obj,Engines{i},Wing,sections);
                
                GeomEst{i-VSE,1}=GeomEstTemp{1,1};
                GeomEst{i-VSE,2}=GeomEstTemp{1,2};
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
        GeomEst=cell(0,2);
    end
else
    % Create empty output variables
    AreaDist{1,2}='Pylons Est';
    AreaDist{1,1}.x=[];
    AreaDist{1,1}.S=[];
end

% AreaDist=AreaDist{~isempty(AreaDist)};
%AreaDist( all(cellfun(@isempty,AreaDist),2), : )=[];

% GeomEst=Pylon3DGeometricEstimation
end

function [area,x,GeomEst]=pylon_est(obj,Engines,MainWings,sections)
%Inputs
Le_limit=obj.Controller.getSetting('EngineLengthPylonMaxLength');
E=Engines.Position;
Le=Engines.Length;
De=Engines.Diameter;
% Creates normalized airfoil
AF=Airfoil(obj.Controller,obj.Controller.getSetting('PylonEstimationAirfoil'));
AFshared = AF.formatAirfoil;
xq=linspace(0,1,sections);
if or(strcmp(Engines.Location,'Main Wing'),strcmp(Engines.Location,'FrontWing'))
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
    
    % dzdx=(LEpe(3)-LEpw(3))/(LEpe(1)-LEpw(1));
    
    % Calculates thickness distribution (no-normalized)
    xa=linspace(0,1,sections)*cp;
    yaU=interp1(AFshared(:,1),AFshared(:,2),xq,'spline',NaN)*cp;
    yaL=interp1(AFshared(:,1),AFshared(:,3),xq,'spline',NaN)*cp;
    t=yaL-yaU;
    
    xaU=linspace(1,0,sections);
    xaL=linspace(0,1,sections);
    yaU=interp1(AFshared(:,1),AFshared(:,2),xaU,'spline',NaN)*cp;
    yaL=interp1(AFshared(:,1),AFshared(:,3),xaL,'spline',NaN)*cp;
    xaU=xaU*cp;
    xaL=xaL*cp;
    % Calculates pylon's slope
    mp=(LEpw(3)-LEpe(3))/(LEpw(1)-LEpe(1));
    if E(2)<0
        %right 2
        GeomEst{1,1}.X=[];
        GeomEst{1,1}.Y=[];
        GeomEst{1,1}.Z=[];
        GeomEst{1,1}.Name='Pylons Est';
        GeomEst{1,2}.X=cat(2,cat(1,xaU'+LEpw(1),xaL'+LEpw(1)),cat(1,xaU'+LEpe(1),xaL'+LEpe(1)));
        GeomEst{1,2}.Y=-cat(2,cat(1,yaU'+LEpw(2),yaL'+LEpw(2)),cat(1,yaU'+LEpe(2),yaL'+LEpe(2)));
        GeomEst{1,2}.Z=cat(2,cat(1,transpose(LEpw(3)*ones(size(xa))),transpose(LEpw(3)*ones(size(xa)))),cat(1,transpose(LEpe(3)*ones(size(xa))),transpose(LEpe(3)*ones(size(xa)))));
        GeomEst{1,2}.Name='Pylons Est';
    elseif E(2)>0
        %left 1
        GeomEst{1,1}.X=cat(2,cat(1,xaU'+LEpw(1),xaL'+LEpw(1)),cat(1,xaU'+LEpe(1),xaL'+LEpe(1)));
        GeomEst{1,1}.Y=cat(2,cat(1,yaU'+LEpw(2),yaL'+LEpw(2)),cat(1,yaU'+LEpe(2),yaL'+LEpe(2)));
        GeomEst{1,1}.Z=cat(2,cat(1,transpose(LEpw(3)*ones(size(xa))),transpose(LEpw(3)*ones(size(xa)))),cat(1,transpose(LEpe(3)*ones(size(xa))),transpose(LEpe(3)*ones(size(xa)))));
        GeomEst{1,1}.Name='Pylons Est';
        GeomEst{1,2}.X=[];
        GeomEst{1,2}.Y=[];
        GeomEst{1,2}.Z=[];
        GeomEst{1,2}.Name='Pylons Est';
    end
elseif strcmp(Engines.Location,'Fuselage')
    cp=Le_limit*Le;
    
    mp=obj.Controller.getSetting('PylonTanLambda');
    PylonIntoFuselage=obj.Controller.getSetting('PylonIntoFuselage');
    if E(2)>0
        mpr=mp;
        Dy=abs((E(2)-De/2)-obj.Aircraft.Parts.Fuselage.Diameter/2*(1-PylonIntoFuselage));
        
        LEpe(1)=E(1);
        LEpw(1)=E(1)-1/mpr*Dy;
        
        LEpe(2)=E(2)-De/2;
        LEpw(2)=LEpe(2)-Dy;
        
        LEpe(3)=E(3);
        LEpw(3)=E(3);
        
        TEpe(1)=E(1)+cp;
        TEpw(1)=E(1)-1/mpr*Dy+cp;
        
        TEpe(2)=E(2)-De/2;
        TEpw(2)=TEpe(2)-Dy;
        
        TEpe(3)=E(3);
        TEpw(3)=E(3);
        
    elseif E(2)<0
        mpl=-mp;
        Dy=abs((E(2)+De/2)+obj.Aircraft.Parts.Fuselage.Diameter/2*(1-PylonIntoFuselage));
        
        LEpe(1)=E(1);
        LEpw(1)=E(1)+1/mpl*Dy;
        
        LEpe(2)=E(2)+De/2;
        LEpw(2)=LEpe(2)+Dy;
        
        LEpe(3)=E(3);
        LEpw(3)=E(3);
        
        TEpe(1)=E(1)+cp;
        TEpw(1)=E(1)+1/mpl*Dy+cp;
        
        TEpe(2)=E(2)+De/2;
        TEpw(2)=TEpe(2)+Dy;
        
        TEpe(3)=E(3);
        TEpw(3)=E(3);
        
    elseif E(2)==0
        Dy=0;
        
        LEpe(1)=E(1);
        LEpw(1)=E(1);
        
        LEpe(2)=E(2)+De/2;
        LEpw(2)=LEpe(2)+Dy;
        
        LEpe(3)=E(3);
        LEpw(3)=E(3);
        
        TEpe(1)=E(1)+cp;
        TEpw(1)=E(1)+cp;
        
        TEpe(2)=E(2)+De/2;
        TEpw(2)=TEpe(2)+Dy;
        
        TEpe(3)=E(3);
        TEpw(3)=E(3);        
    end
    % Calculates thickness distribution (no-normalized)
    xa=linspace(0,1,sections)*cp;
    yaU=interp1(AFshared(:,1),AFshared(:,2),xq,'spline',NaN)*cp;
    yaL=interp1(AFshared(:,1),AFshared(:,3),xq,'spline',NaN)*cp;
    t=abs(yaL-yaU);
    
    xaU=linspace(1,0,sections);
    xaL=linspace(0,1,sections);
    yaU=interp1(AFshared(:,1),AFshared(:,2),xaU,'spline',NaN)*cp;
    yaL=interp1(AFshared(:,1),AFshared(:,3),xaL,'spline',NaN)*cp;
    xaU=xaU*cp;
    xaL=xaL*cp;
    if E(2)<0
        %right 2
        GeomEst{1,1}.X=[];
        GeomEst{1,1}.Y=[];
        GeomEst{1,1}.Z=[];
        GeomEst{1,1}.Name='Pylons Est';
        GeomEst{1,2}.X=cat(2,cat(1,xaU'+LEpw(1),xaL'+LEpw(1)),cat(1,xaU'+LEpe(1),xaL'+LEpe(1)));
        GeomEst{1,2}.Y=cat(2,cat(1,transpose(LEpw(2)*ones(size(xa))),transpose(LEpw(2)*ones(size(xa)))),cat(1,transpose(LEpe(2)*ones(size(xa))),transpose(LEpe(2)*ones(size(xa)))));
        GeomEst{1,2}.Z=-cat(2,cat(1,yaU'+LEpw(3),yaL'+LEpw(3)),cat(1,yaU'+LEpe(3),yaL'+LEpe(3)));
        GeomEst{1,2}.Name='Pylons Est';
    elseif E(2)>0
        %left 1
        GeomEst{1,1}.X=cat(2,cat(1,xaU'+LEpw(1),xaL'+LEpw(1)),cat(1,xaU'+LEpe(1),xaL'+LEpe(1)));
        GeomEst{1,1}.Y=cat(2,cat(1,transpose(LEpw(2)*ones(size(xa))),transpose(LEpw(2)*ones(size(xa)))),cat(1,transpose(LEpe(2)*ones(size(xa))),transpose(LEpe(2)*ones(size(xa)))));
        GeomEst{1,1}.Z=cat(2,cat(1,yaU'+LEpw(3),yaL'+LEpw(3)),cat(1,yaU'+LEpe(3),yaL'+LEpe(3)));
        GeomEst{1,1}.Name='Pylons Est';
        GeomEst{1,2}.X=[];
        GeomEst{1,2}.Y=[];
        GeomEst{1,2}.Z=[];
        GeomEst{1,2}.Name='Pylons Est';
    end
end
% Calculates pylon area distribution
x=linspace(min(LEpe(1),LEpw(1)),max(TEpe(1),TEpw(1)),sections);
area=arrayfun(@(i) pylonarea(i,LEpe,LEpw,TEpe,TEpw,mp,xa,t,cp),x);

% tpw(:,1)=linspace(LEpw(1),TEpw(1),sections);
% tpw(:,2)=interp1(afoil.x,afoil.upper,xq,'spline',NaN)-...
%     interp1(afoil.x,afoil.lower,xq,'spline',NaN);
%
% tpe(:,1)=linspace(LEpe(1),TEpe(1),sections);
% tpe(:,2)=interp1(afoil.x,afoil.upper,xq,'spline',NaN)-...
%     interp1(afoil.x,afoil.lower,xq,'spline',NaN);
% % Calculates pylon area distribution
% x=linspace(min(LEpe(1),LEpw(1)),max(TEpe(1),TEpw(1)),sections);
% area=arrayfun(@(i) pylonarea(i,LEpe,LEpw,TEpe,TEpw,dzdx,tpw,tpe),x);
end

function Sx=pylonarea(x,LEpe,LEpw,TEpe,TEpw,mp,xa,t,cp)
if abs(mp)~=Inf;
    % Define general limits
    xlemin=min([LEpe(1) LEpw(1)]);
    xlemax=max([LEpe(1) LEpw(1)]);
    xtemin=min([TEpe(1) TEpw(1)]);
    xtemax=max([TEpe(1) TEpw(1)]);
    % Defines integral limits: a
    
    if and(xlemin<=x,x<=xlemax)
        a=0  ;
    elseif and(xlemax<x,x<=xtemax)
        a=x-xlemax;
    end
    % Defines integral limits: b
    if and(xlemin<=x,x<=xtemin)
        b=x-xlemin;
    elseif and(xtemin<x,x<=xtemax)
        b=cp;
    end
    % Creates integral range x and y between a and b
    xaint=linspace(a,b);
    taint=interp1(xa,t,xaint,'spline');
    % Integral
    Sx=abs(trapz(xaint,taint*mp));
else
    % if m=Inf
    xa=xa*cp+LEpe(1);
    t=t*cp;
    Sx=interp1(xa,t,x,'spline')*sqrt((LEpe(2)-LEpw(2))^2+(LEpe(3)-LEpw(3))^2);
    
end
end

function A2=pylonarea2(x,LEpe,LEpw,TEpe,TEpw,dzdx,tpw,tpe)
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