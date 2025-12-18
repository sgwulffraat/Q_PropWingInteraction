function [AreaDist]=ADFuselageFairingEst(obj,AreaDistFus)
% Includes the area distribution estimation of the Wing - fuselage fairing
% profile obtained from: Sutton, Lautenberger - 1957 - Effect of body
% countoring having sweptback wings of high AR, onl a percentage of the
% shape is used

%Inputs
Fuselage = obj.Aircraft.findPart('Fuselage');
MainWing = obj.Aircraft.findPart('MainWing');
filepath=mfilename('fullpath');
% Experimental data
filepath=strcat(filepath(1:end-20),'InputFiles');
ContouringExample=load(fullfile(filepath,'SuttonLauten.mat'), 'SuttonLauten');

InterferenceMethod='WingBodyFairing'; % BodyContouring
xh=obj.Controller.getSetting('FairingProportions'); % Proportions from 747


if strcmp(MainWing.Type,'MainWing')
    Wing=MainWing;
elseif strcmp(MainWing.Type,'BoxWing')
    Wing=MainWing.FrontWing;
end

% Calculate wing dimensions at wing root (fuselage)
spanFraction = Fuselage.Diameter*0.5/(Wing.Span/2);
positionLE = getPosOnLeadingEdge(Wing,spanFraction);
positionTE = getPosOnTrailingEdge(Wing,spanFraction);
c=abs(positionLE(1)-positionTE(1));


h=sqrt(xh(4)*max(AreaDistFus{1,1}.S)/pi);
xhcorr=zeros(1,3);
xhcorr(2)=c/h;
xhcorr(1)=xhcorr(2)*xh(1)/xh(2);
xhcorr(3)=xhcorr(2)*xh(3)/xh(2);

if ~strcmpi(obj.Aircraft.Type,'BlendedWingBody') && and(~isempty(Fuselage),strcmp(obj.Aircraft.MainPart,'Fuselage'))
    switch InterferenceMethod
        case 'BodyContouring'
            
            % Estimate body contouring
            xc=transpose(ContouringExample.SuttonLauten(:,1));
            Ac=transpose(ContouringExample.SuttonLauten(:,2));
            
            % Create output variables
            AreaDist{1}.x=linspace(positionLE(1)+min(xc)*c,positionLE(1)+max(xc)*c);
            AreaDist{1}.S=interp1(xc*c+positionLE(1),Ac,AreaDist{1}.x,'spline',0);
            AreaDist{2}='Wing-root fairing';
        case 'WingBodyFairing'
            
            h=c/xhcorr(2);
            x0=0;
            
            % Section I
            alpha=2*atand(1/xhcorr(1));
            x1=h*xhcorr(1);
            R=x1/sind(alpha);
            a=x1;
            b=-R+h;
            x01=linspace(x0,x1);
            f01=sqrt(R^2-(x01-a).^2)+b;
            
            % Section II
            x2=x1+h*xhcorr(2);
            x12=linspace(x1,x2);
            f12=h*ones(size(x12));
            
            % Section III
            beta=2*atand(1/xhcorr(3));
            x3=x2+h*xhcorr(3);
            x23=linspace(x2,x3);
            a=x2;
            R=abs(x3-x2)/sind(beta);
            b=-R+h;
            
            f23=sqrt(R^2-(x23-a).^2)+b;
            
            x=cat(2,x01,x12(2:end),x23(2:end))-x1+positionLE(1);
            Rx=cat(2,f01,f12(2:end),f23(2:end));
            
            xq=linspace(min(x),max(x));
            Rxq=interp1(x,Rx,xq,'spline');
            Sxq=pi*Rxq.^2;
            
            % Create output variables
            AreaDist{1}.x=xq;
            AreaDist{1}.S=Sxq;
            AreaDist{2}='Wing-root fairing';
    end
else
    % Create empty output variables
    AreaDist{1,2}='Wing-root fairing';
    AreaDist{1,1}.x=[];
    AreaDist{1,1}.S=[];
end


end