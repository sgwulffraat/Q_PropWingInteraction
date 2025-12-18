function [LEcurve,TEcurve] = getPlanformShape(obj,Fuselage,FL,Sections)
% function lays out the BWB fuselage planform shape based on input shaping parameters
% Malcom Brown - 11/2016

LEfairingShape = obj.ModuleInput.LEfairingShape;
TEfairingShape = obj.ModuleInput.TEfairingShape;

% number of points in y direction
NoInterPts = Fuselage.vGridSize;

% structural outer widths of each section of the oval pressure shell
OuterWidths = Sections.r2ycenter + Sections.r2;

%% Properties of the main wing 

WingYloc = obj.Controller.getSetting('MainWingYPosition');
WingXloc = obj.Controller.getSetting('MainWingXPosition');

MainWing = obj.Controller.Aircraft.findPart('MainWing');
% on the first run of FC the wing is not yet estimated, therefore a standard dummy wing is used
if isempty(MainWing.SweepsLE)
    SweepsLE = 38;
    Span = sqrt(obj.Aircraft.ConfigurationParameters.WingAspectRatio*obj.Aircraft.Reference.Area)/2-max(OuterWidths);
    Area = (obj.Aircraft.Reference.Area * 0.4)/2;
    Taper = 0.3;
    RootChord = 2*Area/(Span*(1+Taper));
    Dihedral = 3;
    RootAirfoil = Airfoil(obj.Controller,obj.Aircraft.ConfigurationParameters.RootAirfoil);
    TipAirfoil = Airfoil(obj.Controller,obj.Aircraft.ConfigurationParameters.TipAirfoil);
    RootAirfoil.Chord = RootChord;
    TipAirfoil.Chord = RootChord*Taper;
    WingPosition = [WingXloc*FL WingYloc*max(OuterWidths)];
    [~,idx] =  min(abs(Sections.x0-WingPosition(1)));
    WingPosition = [WingPosition Sections.r2zcenter(idx)+(WingPosition(2)-max(OuterWidths))*tand(Dihedral)];
else
    MainWing.getGeometry;   % generate the wing to move airfoils to correct positions and chord lengths
    SweepsLE = MainWing.SweepsLE(1);
    Span = MainWing.Span;
    RootChord = MainWing.RootChord;
    Taper = MainWing.Tapers;
    Dihedral = MainWing.Dihedrals;
    RootAirfoil = MainWing.Sections(1);
    TipAirfoil = MainWing.Sections(2);
    WingPosition = MainWing.Position;
end

WingRootPt = WingPosition;
WingTipPt = WingPosition +[Span*tand(SweepsLE) Span Span*tand(Dihedral)];   %note! span for a non-symmetrical wing is the span of only one wing side

WingRootPtTE = WingRootPt + [RootChord 0 0];
WingTipPtTE = WingTipPt + [RootChord*Taper 0 0];

%%

SecOuterPt1 = [Sections.x0(1) OuterWidths(1) Sections.r2zcenter(1)];
SecOuterPt2 = [Sections.x0(2) OuterWidths(2) Sections.r2zcenter(2)];
SecOuterPt3 = [Sections.x0(3) OuterWidths(3) Sections.r2zcenter(3)];
SecOuterPt4 = [Sections.x0(4) OuterWidths(4) Sections.r2zcenter(4)];

NoseBluntness = obj.ModuleInput.NoseBluntness;
TailBluntness = obj.ModuleInput.TailBluntness;

%% Leading Edge
switch obj.Aircraft.ConfigurationParameters.LEtype
    case 'Structural'
        % Scaling
        v1 = (SecOuterPt1-SecOuterPt2)/norm(SecOuterPt1-SecOuterPt2);
        c1 = (SecOuterPt2(1)*SecOuterPt1(2)-SecOuterPt1(1)*SecOuterPt2(2))/(SecOuterPt2(1)-SecOuterPt1(1));
        if c1 >= 0
            d1 = abs(SecOuterPt1(1)/v1(1));
        else
            d1 = abs(SecOuterPt1(2)/v1(2));
        end
        
        v2 = (SecOuterPt2-SecOuterPt1)/norm(SecOuterPt2-SecOuterPt1);
        d2 = abs((WingRootPt(1) - SecOuterPt2(1))/v2(1));
        
        v3 = (WingRootPt-WingTipPt)/norm(WingRootPt-WingTipPt);
        d3 = abs((WingRootPt(2) - SecOuterPt2(2))/v3(2));
        
        ScalingLE = [d1/norm(SecOuterPt1-SecOuterPt2) d2/norm(SecOuterPt2-SecOuterPt1) d3/norm(WingRootPt-WingTipPt)];
        LEfairingShape = LEfairingShape .* ScalingLE;
        
        % Nose Shaping
        ContPtNose(1,:) = [0 0 Fuselage.CenterAirfoil(1,2)];
        ContPtNose(2,:) = [0 NoseBluntness*SecOuterPt1(2) Fuselage.CenterAirfoil(1,2)];
        ContPtNose(3,:) = PointOnLine(SecOuterPt2,SecOuterPt1,LEfairingShape(1));
        ContPtNose(4,:) = SecOuterPt1;
        
        t = linspace(0,1,NoInterPts);
        bPointsNose = bernsteinMatrix(length(ContPtNose)-1,t);
        NoseShape = bPointsNose*ContPtNose;
        
        % LE wing fairing shaping        
        ContPtLE(1,:) = SecOuterPt2;
        ContPtLE(2,:) = PointOnLine(SecOuterPt1,SecOuterPt2,LEfairingShape(2));
        ContPtLE(3,:) = PointOnLine(WingTipPt,WingRootPt,LEfairingShape(3));
        ContPtLE(4,:) = WingRootPt;
        
        bPointsLE = bernsteinMatrix(length(ContPtLE)-1,t);
        LEfairing = {bPointsLE*ContPtLE};
        
        % LE Curve
        LEstrLine = interp1([0;1],[SecOuterPt1; SecOuterPt2],linspace(0,1,20));
        LEcurve = unique([NoseShape; LEstrLine; cell2mat(LEfairing)],'rows','stable');
        
    case 'Loose'
        d1 = norm(WingTipPt-WingRootPt);
        ScalingTE = [(WingRootPt(2)-max(OuterWidths))/d1 1 1];
        LEfairingShape = LEfairingShape.*ScalingTE;
        
        ScalingLE = max(OuterWidths);
        
        % LE shaping
        ContPtLE(1,:) = [0 0 Fuselage.CenterAirfoil(1,2)];
        ContPtLE(2,:) = [0 NoseBluntness*max(OuterWidths) Fuselage.CenterAirfoil(1,2)];
        ContPtLE(3,:) = PointOnLine(WingTipPt,WingRootPt,LEfairingShape(1));
        ContPtLE(4,:) = WingRootPt;
        
        t = linspace(0,1,NoInterPts);
        bPointsLE = bernsteinMatrix(length(ContPtLE)-1,t);
        LEcurve = bPointsLE*ContPtLE;
        
        
%         % Split LE curve into Nose and Fairing sections
%         endPt = [Sections.x0(1) interp1(LEcurve(:,1),[LEcurve(:,2) LEcurve(:,3)],Sections.x0(1),'spline')];
%         idx = find(LEcurve(:,1)<Sections.x0(1),1,'last');
%         NoseShape = unique([LEcurve(1:idx,:); endPt],'rows','stable');
%         
%         LEfairing = {unique([endPt; LEcurve(idx+1:end,:)],'rows','stable')};
%         
%         % Split TE curve into Tail and Fairing sections
%         if Sections.x0(end) > WingRootPtTE(1)
%             startPt = [Sections.x0(end) interp1(TEcurve(:,1),[TEcurve(:,2) TEcurve(:,3)],Sections.x0(end),'spline')];
%             idx = find(TEcurve(:,1)>Sections.x0(end),1,'last');
%             TailShape = unique([TEcurve(1:idx,:); startPt],'rows','stable');
%             
%             TEfairing = {unique([startPt; TEcurve(idx+1:end,:)],'rows','stable')};
%         else
%             TailShape = TEcurve;
%             TEfairing = {};
%         end
        
end

%% Trailing Edge
switch obj.Aircraft.ConfigurationParameters.TEtype
    case 'Structural'
        % Scaling
        v4 = (SecOuterPt4-SecOuterPt3)/norm(SecOuterPt4-SecOuterPt3);
        d4 = abs(FL - SecOuterPt4(1)/v4(1));
        
        v5 = (SecOuterPt3-SecOuterPt4)/norm(SecOuterPt3-SecOuterPt4);
        d5 = abs((SecOuterPt3(1)-WingRootPtTE(1))/v5(1));
        
        v6 = (WingRootPtTE-WingTipPtTE)/norm(WingRootPtTE-WingTipPtTE);
        d6 = abs((WingRootPtTE(2) - SecOuterPt3(2))/v6(2));
        
        ScalingTE = [d4/norm(SecOuterPt4-SecOuterPt3) d5/norm(SecOuterPt3-SecOuterPt4) d6/norm(WingRootPtTE-WingTipPtTE)];
        TEfairingShape = TEfairingShape .* ScalingTE;
        
        % Tail shaping
        ContPtTail(1,:) = [FL 0 Fuselage.CenterAirfoil(end,2)];
        ContPtTail(2,:) = [FL TailBluntness*SecOuterPt3(2) Fuselage.CenterAirfoil(end,2)];
        ContPtTail(3,:) = PointOnLine(SecOuterPt3,SecOuterPt4,TEfairingShape(1));
        ContPtTail(4,:) = SecOuterPt4;
        
        t = linspace(0,1,NoInterPts);
        bPointsTail = bernsteinMatrix(length(ContPtTail)-1,t);
        TailShape = bPointsTail*ContPtTail;
        
        % TE wing fairing shaping
        ContPtTE(1,:) = SecOuterPt3;
        ContPtTE(2,:) = PointOnLine(SecOuterPt4,SecOuterPt3,TEfairingShape(2));
        ContPtTE(3,:) = PointOnLine(WingTipPtTE,WingRootPtTE,TEfairingShape(3));
        ContPtTE(4,:) = WingRootPtTE;
        
        bPointsTE = bernsteinMatrix(length(ContPtTE)-1,t);
        TEfairing = {bPointsTE*ContPtTE};
        
        % TE curve
        TEstrLine = interp1([0;1],[SecOuterPt4; SecOuterPt3],linspace(0,1,20));
        TEcurve = unique([TailShape; TEstrLine; cell2mat(TEfairing)],'rows','stable');
        
    case 'Loose'
        % Scaling
        d2 = norm(WingTipPtTE-WingRootPtTE);
        ScalingTE = [(WingRootPtTE(2)-max(OuterWidths))/d2 1 1];
        TEfairingShape = TEfairingShape.*ScalingTE;
        % TE shaping
%         ContPtTE(1,:) = [FL 0 Fuselage.CenterAirfoil(end,2)];
%         ContPtTE(2,:) = [FL TailBluntness*max(OuterWidths) Fuselage.CenterAirfoil(end,2)];
%         ContPtTE(3,:) = PointOnLine(WingTipPtTE,WingRootPtTE,TEfairingShape(1));
%         ContPtTE(4,:) = WingRootPtTE;
        ContPtTE(1,:) = [FL 0];
        ContPtTE(2,:) = [FL TailBluntness*max(OuterWidths)];
        temp = PointOnLine(WingTipPtTE,WingRootPtTE,TEfairingShape(1));
        ContPtTE(3,:) = temp(1:2);
        ContPtTE(4,:) = WingRootPtTE(1:2);
        
        t = linspace(0,1,NoInterPts);
        bPointsTE = bernsteinMatrix(length(ContPtTE)-1,t);
        TEcurve = bPointsTE*ContPtTE;
        
        AF = [Fuselage.Airfoils RootAirfoil];
        
        for i = 1:length(AF)
            [~,~,~,upper] = AF(i).getGeometry(true);
            AFteZ(i) = upper(end);
        end
        AFy = [(Fuselage.AirfoilYfracs*Fuselage.Diameter/2) WingRootPt(2)]';
        
        TEz = [];
        for i = 1:length(AFteZ)-1
            pts = TEcurve(find(AFy(i)<=TEcurve(:,2) & TEcurve(:,2)<=AFy(i+1)),2);
            m = (AFteZ(i+1)-AFteZ(i))/(AFy(i+1)-AFy(i));
            c = AFteZ(i)-m*AFy(i);
            TEz = [TEz; m.*pts+c];
        end
        
        TEcurve = unique([TEcurve TEz],'rows','stable');
        
    case 'LooseStraight'
        d1 = TEfairingShape(1)*Fuselage.Diameter/2;
        noPts = floor(NoInterPts*d1/WingRootPtTE(2));
        
        ys = linspace(0,d1,noPts)';
        xs = FL - tand(TEfairingShape(2))*ys;
        TEcurve = [xs ys];
        
        d2 = WingRootPtTE(2)-d1;
        noPts = NoInterPts - noPts;
        
        ys = linspace(d1,WingRootPtTE(2),noPts)';
        dx = TEcurve(end,1)-WingRootPtTE(1);      
        angle = atand(dx/d2);
        xs = TEcurve(end,1) - tand(angle)*(ys-d1);
        TEcurve = [TEcurve; xs ys];       

        AF = [Fuselage.Airfoils RootAirfoil];
        for i = 1:length(AF)
            [~,~,~,upper] = AF(i).getGeometry(true);
            AFteZ(i) = upper(end);
        end
        AFy = [(Fuselage.AirfoilYfracs*Fuselage.Diameter/2) WingRootPt(2)]';
        TEz = [];
        for i = 1:length(AFteZ)-1
            pts = TEcurve(find(AFy(i)<=TEcurve(:,2) & TEcurve(:,2)<AFy(i+1)),2);
            m = (AFteZ(i+1)-AFteZ(i))/(AFy(i+1)-AFy(i));
            c = AFteZ(i)-m*AFy(i);
            TEz = [TEz; m.*pts+c];
        end
        TEz(end+1) = m*TEcurve(end,2)+c;
        
        TEcurve = unique([TEcurve TEz],'rows','stable');

end

% Fairings = [LEfairing,TEfairing];

end

function [Pt] = PointOnLine(Pt1,Pt2,Shape)
if Shape == 1
    Pt = Pt1;
elseif Shape == 0
    Pt = Pt2;
else
    Vnorm = (Pt2 - Pt1)/norm(Pt2-Pt1);
    %     d = Pt1(2)*(Shape - 1)/Vnorm(2);
    %     dy = Pt1(2)*(Shape - 1);
    d = norm(Pt2-Pt1);
    dx = Shape*d*Vnorm(1);
    dy = Shape*d*Vnorm(2);
    dz = Shape*d*Vnorm(3);
    
    Pt = Pt2 + [dx dy dz];
end
end