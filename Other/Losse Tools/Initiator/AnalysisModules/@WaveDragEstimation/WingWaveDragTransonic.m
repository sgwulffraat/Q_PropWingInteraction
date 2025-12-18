function [CDw_wing] = WingWaveDragTransonic(obj,Wing,M)
% [CDw_wing,airfoil_type] = WingWaveDragTransonic(obj,Wing,M)
% Calculates the wave drag of a wing using the method chosen in settings.xml
AvailableMethods={'Delta','Delta+ESDU','McDevitt','McDevitt+Torenbeek','Korn+Lock4','SCCorrelations'};
filepath=mfilename('fullpath');
filepath=strcat(filepath(1:end-21),'InputFiles');

if Wing.Symmetric
    WingArea = Wing.Area;
    Span=Wing.Span;
    AR=Span^2/(WingArea);
    eqWing = Wing.equivalentWing(false);
else
    WingArea = 2*Wing.Area;
    Span=2*Wing.Span;
    AR=Span^2/(WingArea);
    eqWing = Wing.equivalentWing(false);
end

TcRatios=Wing.TcRatios;
Sweep025=eqWing.Sweep(0.25);
Sweep050=eqWing.Sweep(0.5);
Sweep000=eqWing.Sweep(0);
SectionPositions=Wing.SectionPositions;
Chords=Wing.getChords;
Taper_eq = eqWing.Taper;

% Checks type of airfoil and reads settings according to type of airfoil
AirfoilType=obj.airfoil_type_check(Wing,obj);
switch AirfoilType
    case 'SC(2)'
        WingWaveDragMethod=obj.Controller.getSetting('WingWaveDragEstimationMethodSC');
    case 'Conventional'
        WingWaveDragMethod=obj.Controller.getSetting('WingWaveDragEstimationMethodNonSC');
end

try
    % AeroResults = obj.Controller.getModuleResults('AVLAero');
    % AeroModule = obj.Controller.getModuleHandle('AVLAero');
    % surfaceResults = AeroModule.getSurfaceResults(AeroResults.MTOMCruise.Mach, AeroResults.MTOMCruise.Alpha, AeroResults.MTOMCruise.elevator);
	AVLResults = obj.Controller.getModuleResults('AVLVLM');
    if strcmp(obj.Aircraft.Type,'Prandtl')
        if (strcmp(Wing.Name,'FrontWing'))
            % CL_des = surfaceResults.FrontWing.CL*obj.Aircraft.Reference.Area/Wing.Area;
			CL_des = 2*AVLResults.DesignCruise.Cruise.Surfaces.FrontWing.CL*obj.Aircraft.Reference.Area/Wing.Area;
        elseif (strcmp(Wing.Name,'RearWing'))
            % CL_des = surfaceResults.RearWing.CL*obj.Aircraft.Reference.Area/Wing.Area;
			CL_des = 2*AVLResults.DesignCruise.Cruise.Surfaces.RearWing.CL*obj.Aircraft.Reference.Area/Wing.Area;
        end
    else
        % CL_des = surfaceResults.MainWing.CL*obj.Aircraft.Reference.Area/WingArea;      % CL_des according to Torenbeek
		CL_des = 2*AVLResults.DesignCruise.Cruise.Surfaces.MainWing.CL*obj.Aircraft.Reference.Area/WingArea;      % CL_des according to Torenbeek
    end
catch
    obj.showMessage('AVL results not available; setting CL_des=0.5')
    CL_des=0.5;
end

% Checks the method used, if unknown uses Delta Method
CheckUnknownMethod=false(size(AvailableMethods));
for i=1:length(AvailableMethods)
    CheckUnknownMethod(i)=strcmp(WingWaveDragMethod,AvailableMethods{i});
end
if all(~CheckUnknownMethod)
    obj.showMessage(strcat('Unknown wing wave drag estimation method: ',WingWaveDragMethod,'. Check settings! Delta Method has been used instead'));
    WingWaveDragMethod='Delta';
end

% Executes method deffined in settings according to the type of airfoil
switch WingWaveDragMethod
    case {'Delta','Delta+ESDU'}
        % Calculates t/c_average=FrontalArea/PlanformArea
        FArea=zeros(1,length(SectionPositions)-1);
        TArea=zeros(1,length(SectionPositions)-1);
        for i=1:length(SectionPositions)-1
            FArea(i)=(TcRatios(i)*Chords(i)+TcRatios(i+1)*Chords(i+1))/2*(Wing.SectionPositions(i+1)-Wing.SectionPositions(i));
            TArea(i)=(Chords(i)+Chords(i+1))/2*(Wing.SectionPositions(i+1)-Wing.SectionPositions(i));
        end
        TcRatio_avg=sum(FArea)/sum(TArea);
        method='spline';
        % Load Method data
        load(fullfile(filepath,'DeltaMethod.mat'))
        
        % Wave drag - zero lift
        % Feagin - 1978 - Delta method (Figures 1, 3, 10)
        
        % Reads curvature of the airfoils and calculates it at 70% span
        % position
        h=zeros(1,length(Wing.Sections));
        for i = 1:length(Wing.Sections)
            AF = Wing.Sections(i);
            h(i) = max(AF.Shared(:,5))*100;
        end
        hc_avg=interp1(SectionPositions,h,0.7,'linear');
        % Estimates C_L ideal
        if TcRatio_avg>=0.065
            xq2=interp1(DM01a.x1,DM01a.x2,AR,'linear','extrap');
            CL_ideal=xq2*cosd(Sweep025)*(1+hc_avg/10)/sqrt(AR);
        elseif TcRatio_avg<0.065
            CL_ideal=interp1(DM01b.x1,DM01b.x2,AR*TcRatio_avg^(2/3),'spline','extrap');
        end
        
        % Estimates M div in a 2 dimensional flow
        switch AirfoilType
            case 'SC(2)'
                M_D2D1=interpn(DM03a.x1,DM03a.x2,DM03a.x3,TcRatio_avg^(2/3),CL_ideal,method);
            case 'Conventional'
                M_D2D1=interpn(DM03b.x1,DM03b.x2,DM03b.x3,TcRatio_avg^(2/3),CL_ideal,method);
        end
        M_D2D=sqrt(M_D2D1+1);
        
        switch WingWaveDragMethod
            case 'Delta'
                method='spline';
                DM_AR=interp1(DM04b.x1,DM04b.x2,1/AR,method,'extrap');
                DM_Lc4=interp1(DM04a.x1,DM04a.x2,Sweep025,method,'extrap');
                M_des=M_D2D+DM_AR+DM_Lc4;
                
            case 'Delta+ESDU'
                % Corrects the Delta method results according to the correlations proposed in ESDU 78009
                % M_des=M_D2D;
                % Correction from 2D to 3D according to ESDU 78009 section 3
                % Roof-top extent estimated from ESDU78018 Figures 3-5
                load(fullfile(filepath,'ESDU78018.mat'))
                options = optimoptions('fmincon','Algorithm','Active-set','display','none');
                X_Rc=fmincon(@(x) abs(interpn(ESDU78018.x1,ESDU78018.x2,ESDU78018.x4,ESDU78018.x3,M_D2D,TcRatio_avg,x,'linear')-CL_des),0.5,[],[],[],[],0.4,0.6,[],options);
                M_des=obj.ESDUcorrelations(M_D2D,Sweep000,[],Sweep050,TcRatio_avg,AR,X_Rc,[],obj,'M');
        end
        % Estimates Delta Delta CDw_wing at zero lift
        xq3=interpn(DM10.x1,DM10.x2,DM10.x3,M-M_des,TcRatio_avg^(2/3),'linear',NaN);
        CDw0=xq3.*(TcRatio_avg^(5/3)*(1+hc_avg/10));
        CDw0=CDw0';
        % Pressure drag - Due to lift
        % Feagin - 1978 - Delta method (Figures 16 - 20)
        %Calculates Delta CDp due to lift
        if AR*TcRatio_avg^(1/3)>6
            xq3=6;
        else
            xq3=AR*TcRatio_avg^(1/3);
        end
        DCL=CL_des-CL_ideal;
        warning('off','MATLAB:interpn:NaNstrip');
        xq4=interpn(DMDCL.x1,DMDCL.x2,DMDCL.x3,DMDCL.x4,M-M_des,DCL,xq3,'linear');
        warning('on','MATLAB:interpn:NaNstrip');
        CDp=xq4*TcRatio_avg^(1/3)*(1+hc_avg/10);
        CDp=CDp'-min(CDp);
        % Wing wave drag
        TCDw=CDw0+CDp;
        TCDw=TCDw-min(TCDw);
        
    case {'McDevitt','McDevitt+Torenbeek'}
        % Generates CDw vs Mach curve from DATCOM graphical methods
        
        % Average weighted according to span section
        TcRatio_avg=sum((TcRatios(1:end-1)+diff(TcRatios)./2).*diff(Wing.SectionPositions))/sum(diff(Wing.SectionPositions));
        
        % Wave drag - zero lift
        load(fullfile(filepath,'DATCOM_4_1_5_1_29.mat'))
        
        method='spline';
        
        xq1=sign(M.^2-1).*sqrt(abs(M.^2-1))/(TcRatio_avg)^(1/3);
        xq2=AR*TcRatio_avg^(1/3);
        
        if xq2>4
            xq2=4; % For high A*(t/c) ratios assumes the same curve
        end
        
        xq3=interpn(DATCOM_4_1_5_1_29.x1,DATCOM_4_1_5_1_29.x2,DATCOM_4_1_5_1_29.x3,xq1,xq2,method,NaN);
        CDw0=xq3*(TcRatio_avg)^(5/3);
        
        % Corrects maximum CDw and Mdd for sweep at c/4
        x1=M/(cosd(Sweep025))^(1/2);
        x2=CDw0;
        CDw0=interp1(x1(~isnan(x2)),x2(~isnan(x2)),M,'pchip',NaN);
        CDw0=CDw0*(cosd(Sweep025))^2.5;
        
        % Wave drag - Due to lift
        % Loads data
        load(fullfile(filepath,'DATCOM_4_1_5_2_55.mat'))
        % Estimates wing wave drag due to lift
        method='spline';
        xq1=(M.^2-1)/(TcRatio_avg)^(1/3);
        xq2=AR*TcRatio_avg^(1/3);
        xq3=Taper_eq;
        xq4=AR*tand(Sweep000);
        x2lim=max(max(max(max(max(DATCOM_4_1_5_2_55.x2,2)))));
        x4lim=[min(min(min(min(DATCOM_4_1_5_2_55.x4)))),...
            max(max(max(max(DATCOM_4_1_5_2_55.x4))))];
        if xq2>x2lim
            xq2=x2lim;
        end
        if xq4>x4lim(2)
            x5_0=interpn(DATCOM_4_1_5_2_55.x1,DATCOM_4_1_5_2_55.x2,DATCOM_4_1_5_2_55.x3,DATCOM_4_1_5_2_55.x4,DATCOM_4_1_5_2_55.x5,xq1,xq2,xq3,x4lim(1),method);
            x5_6=interpn(DATCOM_4_1_5_2_55.x1,DATCOM_4_1_5_2_55.x2,DATCOM_4_1_5_2_55.x3,DATCOM_4_1_5_2_55.x4,DATCOM_4_1_5_2_55.x5,xq1,xq2,xq3,x4lim(2),method);
            xq5=arrayfun(@(x21,x22) interp1(x4lim,[x21 x22],xq4,'linear','extrap'),x5_0,x5_6);
        else
            xq5=interpn(DATCOM_4_1_5_2_55.x1,DATCOM_4_1_5_2_55.x2,DATCOM_4_1_5_2_55.x3,DATCOM_4_1_5_2_55.x4,DATCOM_4_1_5_2_55.x5,xq1,xq2,xq3,xq4,method);
        end
        DCDi=xq5'*CL_des^2/TcRatio_avg^(-1/3);
        
        % Wing wave drag
        CDp=DCDi;
        TCDw=CDw0+CDp;
        TCDw=TCDw-min(TCDw);
        
        switch WingWaveDragMethod
            case 'McDevitt+Torenbeek'
                % Moves DATCOM curve according to Torenbeek 3d prediction
                % and airfoil type
                Mdiv_Tor3D=obj.TorenbeekMdd(AirfoilType,TcRatio_avg,Sweep050,CL_des,'3D');
                M_divest=obj.FindMdd(M,TCDw-min(TCDw),obj);
                TCDw=interp1(M(~isnan(TCDw))-M_divest+Mdiv_Tor3D,TCDw(~isnan(TCDw)),M,method,NaN);
        end
        
    case 'Korn+Lock4'
        % Average weighted according to span section
        TcRatio_avg=sum((TcRatios(1:end-1)+diff(TcRatios)./2).*diff(Wing.SectionPositions))/sum(diff(Wing.SectionPositions));
        
        % Check if airfoil section is supercritical
        if strcmp(AirfoilType,'SC(2)')
            kA = 0.95;
        else
            kA = 0.87;
        end
        
        % Estimates wave drag coeffient
        M_dd = (kA/cosd(Sweep050)) - (CL_des/(10*cosd(Sweep050)^3)) - (TcRatio_avg/cosd(Sweep050)^2);
        M_Crit = M_dd - 0.108;
        TCDw=zeros(size(M));
        for i=1:length(M)
            if M(i) > M_Crit
                TCDw(i)=20*(M(i) - M_Crit)^4;
            else
                TCDw(i)= 0;
            end
        end
        CDp=NaN(size(M));
        CDw0=NaN(size(M));
    case 'SCCorrelations'
        % Load method data
        SCData=load(strcat(filepath,'\PXPY.mat'));
        PX010=SCData.PX010;
        PX014=SCData.PX014;
        PX017=SCData.PX017;
        PY010=SCData.PY010;
        PY014=SCData.PY014;
        PY017=SCData.PY017;
        
        % Average weighted according to span section
        TcRatio_avg=sum((TcRatios(1:end-1)+diff(TcRatios)./2).*diff(Wing.SectionPositions))/sum(diff(Wing.SectionPositions));
        
        % Creates method matrix
        x=[-1/3 -2 1/6];
        method='pchip';
        xq=linspace(min(min(cat(1,PX010,PX014,PX017))),max(max(cat(1,PX010,PX014,PX017))),100);
        yq=[0.10; 0.14; 0.17];
        zq(1,:)=interp1(PX010,PY010,xq,method,NaN);
        zq(2,:)=interp1(PX014,PY014,xq,method,NaN);
        zq(3,:)=interp1(PX017,PY017,xq,method,NaN);
        [xq,yq]=meshgrid(xq,yq);
        
        % Transforms three-dimensional lift coefficient to two-dimensional
        % according to ESDU 78009
        cl = fminsearch(@(clx) abs(clx-obj.ESDUcorrelations(CL_des,[],Sweep025,[],[],[],[],[],[],'C_L')),CL_des);
        
        % Estimates wave drag coeffient
        Mtc=sign(M.^2-1).*sqrt(sign(M.^2-1).*(M.^2-1))./TcRatio_avg^x(3);
        Z=interp2(xq,yq,zq,Mtc,TcRatio_avg,'linear',NaN);
        cd=Z./(TcRatio_avg^x(1).*cl.^x(2));
        
        % Transforms two-dimensional wave drag coefficient to three-dimensional
        % according to ESDU 78009
        CDw=obj.ESDUcorrelations(cd,[],[],Sweep050,[],[],[],[],[],'C_Dw');
        TCDw=CDw-CDw(1);
        CDp=NaN(size(M));
        CDw0=NaN(size(M));
    otherwise
        % Creates empty output variable
        TCDw=zeros(size(M));
        CDp=zeros(size(M));
        CDw0=zeros(size(M));
        obj.showMessage(strcat('Unknown wing wave drag estimation method: ',WingWaveDragMethod,' Check settings!'));
end

if all(isnan(TCDw))
    %     error(['Unknown wing wave drag using method: ',WingWaveDragMethod]);
    prevRes = obj.Controller.getModuleResults('WaveDragEstimation');
    
    if ~isempty(fieldnames(prevRes))
        warning('Wave drag estimation failed, using previous result')
%         keyboard
    else
        warning('Wave drag estimation failed, using hardcoded value of 30 cts')
        temp = CDw0;
        temp(~isnan(temp))=1;
        TCDw = 0.0030*temp;
    end
end


% Creates output variable
CDw_wing.M=M;
CDw_wing.CDw0=CDw0;
CDw_wing.TCDw=TCDw;
CDw_wing.CDp=CDp;
CDw_wing.CL=CL_des;
CDw_wing.Sweep025=Sweep025;
CDw_wing.Sweep050=Sweep050;
CDw_wing.Sref=WingArea;
CDw_wing.AirfoilType=AirfoilType;
end


