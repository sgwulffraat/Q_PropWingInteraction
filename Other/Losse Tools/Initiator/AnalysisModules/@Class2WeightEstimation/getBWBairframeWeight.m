function [partResult,MassBreakdown] = getBWBairframeWeight(obj,part,methodResult)

[So_dash,cko,cki,cr,tau_ko,tau_ki,tau_r,eo,ei,sweepFquart,sweepFhalf] = HoweEquivalentGeom(obj);
fus = obj.Aircraft.findPart('Fuselage');
wing = obj.Aircraft.findPart('MainWing');
eng = obj.Aircraft.findPart('Engine');
gear = obj.Aircraft.findPart('LandingGear');
%% Mass of outer wing
So = 2*wing.Area;
b = obj.Aircraft.Reference.Span;
bo = 2*wing.Span;
Ao = bo^2/So;

Si = fus.PlanformArea;

N = obj.Controller.getSetting('MaxLoadFactor') * obj.Controller.getSetting('SafetyFactor');

if obj.Aircraft.ConfigurationParameters.CompositeStructures(2)
    % Carbon Fibre
    A_bar = 1.5;
    f_lim = 350e6;   
    rho_o = 1900;
else
    % Aluminium light alloy
    A_bar = 1.38;
    f_lim = 352e6;
    rho_o = 2700;
end

% Mass of outer wing cover

Mt = obj.WeightResults.HarmonicMission.MTOM;
Mzf = obj.WeightResults.HarmonicMission.ZFM;
Mp = obj.WeightResults.HarmonicMission.PLM;

yk = bo/b;

% bending relief factor
fuelVolWing = wing.getFuelVolume;
fuelCG = wing.getFuelTankCG;
fuelCG = (fuelCG(2)-wing.Position(2))/wing.Span;
FD = obj.Controller.getSetting('FuelDensity');
Qo = fuelVolWing/(obj.WeightResults.HarmonicMission.FM/FD);
if Qo < 1; Qo = 1; end

if wing.Winglets
    Vd = obj.Controller.getSetting('DiveMachFactor')*obj.Aircraft.Requirements.CruiseSpeed;
    Mv = 0.1*Vd*wing.Winglet.Area^1.15;
else
    Mv = 0;
end

% ro = 1-(0.042 +0.84*Qo*(1-Mzf/Mt)+4.55*Mv/Mt)*yk;
ro = 1-(0.042 +0.84*Qo*(9*0.5*(Mt-Mzf)*9.81*fuelCG/(2*Mt*9.81))+4.55*Mv/Mt)*yk;

fak = A_bar*(0.727*N*Mt*Ao*ro*(1+wing.Tapers(1))*secd(wing.Sweeps(0.25))*secd(wing.Sweeps(0.5))*yk^2 ...
    *(1+0.375*yk)/(eo*(cko*tau_ko)^1.5))^0.5*1e5;

fa_bar = fak/f_lim;
if fa_bar < 1; fa_bar = 1; end

Do = 0.85*(N*Mt*b^3*ro*eo*secd(wing.Sweeps(0.25))*secd(wing.Sweeps(0.5))*yk^4*(1+0.375*yk))^0.5...
    *(So_dash/So)*(rho_o*fa_bar/A_bar)*(cko/tau_ko)^0.25*1e-5;

% Mass of ribs
Mro = 4.4*So*eo*(cko*tau_ko)^0.5*(1+0.35*wing.Tapers(1))*rho_o*1e-3;

% Penalties
if wing.Winglets
    Ftip = 0.1*(2*wing.Winglet.Area/So);
else
    Ftip = 0.002;
end

if obj.Aircraft.ConfigurationParameters.CompositeStructures(2)
    Fcf = -0.005;
else
    Fcf = 0;
end

Fo = (0.02*Mt + (Fcf)*Mt)*yk + Ftip*Mt;

% penalties not colplete!! still to implement:
% - flap types; spoilers; engines on outer wing

Mwo = Do + Mro + Fo + 2*Mv;
% Results - if current part is a wing mass calculation completed, code exits
if isa(part,'Wing')
    % Total outer wing mass
    partResult.Mass = Mwo;
%     if obj.EmpiricalCG
        [CGw] = wing.getCG;
        partResult.CG = CGw;       
%     end
MassBreakdown = [];
    return
end
% else continues to fuselage mass

%% Mass of inner wing (fuselage)

if obj.Aircraft.ConfigurationParameters.CompositeStructures(1)
    % Carbon Fibre
    A_bar = 1.5;
    f_lim = 350e6;
    rho_i = 1900;
else
    % Aluminium light alloy
    A_bar = 1.38;
    f_lim = 352e6;
    rho_i = 2700;
end

tau_bar = tau_ki/tau_r;

% relief factor
engOnWing = 0;
Pj = []; yj = [];
for i = 1:length(eng)
    if strcmpi(eng{i}.Location,'Fuselage') && eng{i}.Position(2)>0 
        engOnWing = engOnWing+1;
        data = GeometryEstimation.sumMassesCG(methodResult.(['Engine' num2str(i)]));
        Pj(end+1) = data.Mass;
        yj(end+1) = 2*data.CG(2)/b;
    end
end

if isfield(obj.MethodResults,'Parts')
    for t = 1:length(gear)
        if gear{t}.Position(2) > 0 && strcmpi(gear{t}.Type,'MainGear')
            Pj(end+1) = obj.MethodResults.Parts.(['MainGear' num2str(t)]).Mass;
            yj(end+1) = 2*obj.MethodResults.Parts.(['MainGear' num2str(t)]).CG(2)/b;
        end
    end
end

fuelVolFus = fus.getFuelVolume;
FD = obj.Controller.getSetting('FuelDensity');
Qi = fuelVolFus/(obj.WeightResults.HarmonicMission.FM/FD);
if Qo == 1; Qi = 0; end


ri = 1- (0.12+0.114*(1-0.63*yk) + 2.27*(1-0.63*yk)*(Qo+Qi)*(9*0.5*(Mt-Mzf)*9.81*fuelCG/(2*Mt*9.81))...
    +4.55*Mv/Mt + 0.76*Mp/Mt*((cr+2*cki)/(cr+cki)) + 4.55*sum(Pj.*yj)/Mt);

if ri < 0.1; ri = 0.1; end

r_bar = ri/ro;

Di = 1.52*(N*Mt*b^3*ro*ei*secd(sweepFquart)*secd(sweepFhalf)/(tau_bar+1))^0.5...
    *((1-yk)-0.46*(1-yk)^2.5)*(1+0.53*r_bar)*(cr/tau_r)^0.25*(rho_i/A_bar)*1e-5;

Mri = 4.4*Si*ei*(cr*tau_r)^0.5*(1+0.35*cki/cr)*rho_i*1e-3;

% penalties
if isempty(gear)
    Nmg = 2;
else
    Nmg = sum(cellfun(@(p) strcmpi(p.Type,'MainGear'),gear));
end
Fmg = 0.004*Nmg;

allEngOnWing = sum(cellfun(@(p) strcmpi(p.Location,'Fuselage'),eng)); 

if 2<= allEngOnWing && allEngOnWing<=4
    Fpp = 0.0005+0.00025*allEngOnWing;
end

if obj.Aircraft.ConfigurationParameters.CompositeStructures(1)
    Fcf = -0.005;
else
    Fcf = 0;
end

Fi = (0.02*Mt + (Fcf)*Mt)*(1-yk) + (Fmg + Fpp)*Mt;

Mwi = Di + Mri + Fi;

% penalties for pressurisation, payload and other secondary items

CabinAlt = obj.Controller.getSetting('FWEMinimumCabinAltitude');
cabAtm = Atmosphere(CabinAlt);
cruiseAtm = Atmosphere(obj.Aircraft.Requirements.Altitude);
delta_p = (cabAtm.Pressure-cruiseAtm.Pressure)/1e5;

% nose section
Spres = surfaceArea(fus.Surface.Nose); % geometry (and thus surface area) includes fore pressure bulkhead as it should
radii = [fus.Sections.r1(1) fus.Sections.r2(1) fus.Sections.r3(1)];
B = 2*max(radii);
if obj.Aircraft.ConfigurationParameters.CompositeStructures(1)
    ftN = 1.4;
elseif 0<=B && B<=2
    ftN = 0.8;
elseif 2<B && B<=6
    ftN = (0.8+0.05*(B-2));
else
    ftN = 1.0;
end

Mnp = 1.2*B*Spres*delta_p*rho_i/ftN*1e-3;


% leading edge extensions !!!!! not done yet !!!!!

% nose gear bay
Mng = 0.003*Mt;

% windscreen - accurate windscreen data not available so using typical value
Mws = 320;

% Crew cabin floor in nose (assumed 11m2)
Scf = 11;
Mcf = (7+1.2*B)*Scf;

Mmisc = 0.002*Mt;

Mnose = Mnp + Mng + Mws + Mcf + Mmisc;

% payload section

[x,y,z] = fus.Surface.PressureShell.getGeometry;

for i = 1:length(fus.Sections.x0)-1   
    id = find(fus.Sections.x0(i)<=x(1,:) & x(1,:)<=fus.Sections.x0(i+1));
    xc = x(:,id); yc = y(:,id); zc = z(:,id);
%     id = find(yc(:,1)>=0);
%     xc = xc(id); yc = yc(id); zc = zc(id);
            
    y1 = 0;
    z1 = fus.Sections.r1zcenter(i) + fus.Sections.r1(i);
    a(1) = fus.Sections.a1(i);
    a(2) = fus.Sections.a2(i);
    a(3) = fus.Sections.a3(i);
    for j = 1:3
        ryc = fus.Sections.(['r' num2str(j) 'ycenter'])(i);
        rzc = fus.Sections.(['r' num2str(j) 'zcenter'])(i);
        r = fus.Sections.(['r' num2str(j)])(i);
%         a = fus.Sections.(['a' num2str(j)])(i);        
        ac = sum(a(1:j));
%         if j ~=2
            y2 = ryc + r*sin(ac);
            z2 = rzc + r*cos(ac);
%         else
%             z2 = rzc + r*cos(pi-fus.Sections.a3(i));
%         end
        [~,idy1] = min(abs(yc(yc(:,1)>=0)-y1) + abs(zc(yc(:,1)>=0)-z1));
        [~,idy2] = min(abs(yc(yc(:,1)>=0)-y2) + abs(zc(yc(:,1)>=0)-z2));
        xj = xc(idy1:idy2,:); yj = yc(idy1:idy2,:); zj = zc(idy1:idy2,:);
        xc(idy1:idy2-1,:) = []; yc(idy1:idy2-1,:) = []; zc(idy1:idy2-1,:) = [];

        h = surface(xj,yj,zj,'Visible','off');
        p = surf2patch(h);
        Sj = meshSurfaceArea(p.vertices,p.faces);
        if isnan(Sj)
            error('nan surface area of pressure vessel')
        end
        
        d_mean = 2*mean(fus.Sections.(['r' num2str(j)])(i:i+1));
        
        if obj.Aircraft.ConfigurationParameters.CompositeStructures(1)
            ftJ = 1.4;
        elseif 0<=d_mean && d_mean<=2
            ftJ = 0.8;
        elseif 2<d_mean && d_mean<=6
            ftJ = (0.8+0.05*(d_mean-2));
        else
            ftJ = 1.0;
        end
        
        MpmR(j) = 0.6*delta_p*rho_i*d_mean*Sj/ftJ*1e-3;
        y1 = y2;
        z1 = z2;
    end
    
    MpmSec(i) = sum(MpmR);
%     d2_mean = 2*mean(fus.Sections.r2(i:i+1));
%     d3_mean = 2*mean(fus.Sections.r3(i:i+1));
    
end

Mpm = 2*sum(MpmSec); % *2 since only y>0 half calculated

% pressure bulkheads
h_bar = 1.0; % domed bulkhead
Spb = 2*surfaceArea(fus.Surface.AftPresBulkhead);
Mpb = 6.5*h_bar*Spb*delta_p*rho_i*1e-3;

% cabin floor
Mpaxf = 4*fus.Cabins{1}.FloorArea*rho_i*1e-3;

% cargo floor
Mcargof = 4*fus.CargoBays{1}.FloorArea*rho_i*1e-3;

Mfpay = Mpm + Mpb + Mpaxf + Mcargof;

% secondary fuselage structures
% doors
doorAreas = cellfun(@(x) x.Width*x.Height,fus.Cabins{1}.Exits);
Mdoor = 60*sum(doorAreas)*2;  % *2 since only doors one side of the fus

Mwindow = 0.003*Mt;         % suggested value from Howe since no info on window area is available in Initiator yet

Msec = Mdoor + Mwindow;

MFf = Mnose + Mfpay + Msec;

MassBreakdown.Cover = Di/Mt;
MassBreakdown.CoverOuter = Do/Mt;
MassBreakdown.Ribs = Mri/Mt;
MassBreakdown.RibsOuter = Mro/Mt;
MassBreakdown.Penalties = Fi/Mt;
MassBreakdown.PenaltiesOuter = Fo/Mt;
MassBreakdown.WingFunctionTotal = (Mwi + Mwo)/Mt;
MassBreakdown.Nose = Mnose/Mt;
MassBreakdown.PressMembrane = Mpm/Mt;
MassBreakdown.Bulkhead = Mpb/Mt;
MassBreakdown.PaxFloor = Mpaxf/Mt;
MassBreakdown.CargoFloor = Mcargof/Mt;
MassBreakdown.Doors = Mdoor/Mt;
MassBreakdown.Windows = Mwindow/Mt;
MassBreakdown.FuselageFunctionTotal = MFf/Mt;
MassBreakdown.FuselageTotal = (Mwi + MFf)/Mt;

if isa(part,'Fuselage')
    partResult.Mass = Mwi + MFf;
    % first estimation of CG
%     if obj.EmpiricalCG
        % Planform area of fuselage (including fairing up to wing root)
        TEx = interp1(fus.TEcurve(:,2),fus.TEcurve(:,1),fus.LEcurve(:,2),'spline');
        Chords = TEx-fus.LEcurve(:,1);
        d = diff(fus.LEcurve(:,1));
        l = diff(fus.LEcurve(:,2));
        for t = 1:length(fus.LEcurve(:,2))-1
            co = Chords(t+1);
            ci = Chords(t);
            cx = (2*co*d(t) + co^2 +d(t)*ci + co*ci +ci^2)/(3*(ci+co)) + fus.LEcurve(t,1);
            A(t) = l(t)*(co+ci)/2;
            Acx(t) = A(t)*cx;
        end
        cx = sum(Acx)/sum(A);
        cy = 0;
        cz = fus.Position(3);
        partResult.CG = [cx cy cz];
%     end
    
end

end

function FuseGeom(obj,fus)


[x,y,z] = fus.getGeometry;

temp = interp1(fus.LEcurve(:,1),[fus.LEcurve(:,2) fus.LEcurve(:,3)],fus.NoseLength);
LEnoseInt = [fus.NoseLength temp(1) temp(2)];

idx = find(x <= fus.NoseLength & y >=0 & z>min(fus.LEcurve(:,3)));

idx = find(y(:,1)<=LEnoseInt(2) & y(:,1)>=0);

for j = 1:length(idx)
    id = (x(idx(j),:)<=fus.NoseLength);
    xs{j} = x(idx(j),id);
    ys{j} = y(idx(j),id);
    zs{j} = z(idx(j),id);
end

l = max(cellfun(@(x) length(x),xs));

xN = NaN*ones(length(xs),l);
yN = NaN*ones(length(xs),l);
zN = NaN*ones(length(xs),l);

for j = 1:length(xs)
    m = length(xs{j});
    xN(j,1:m) = xs{j};
    yN(j,1:m) = ys{j};
    zN(j,1:m) = zs{j};
end

h = surface(xN,yN,zN);
p = surf2patch(h);
g=0;
for f = 1:length(p.vertices)
    if ~any(isnan(p.vertices(f,:)))
        g = g+1;
        q.vertices(g,:) = p.vertices(f,:);
    end
end


Area = meshSurfaceArea(q.vertices,p.faces)

end

function [So_dash,cko,cki,cr,tau_ko,tau_ki,tau_r,eo,ei,sweepFquart,sweepFhalf] = HoweEquivalentGeom(obj)

fus = obj.Aircraft.findPart('Fuselage');
wing = obj.Aircraft.findPart('MainWing');

mLE = (wing.Position(1)-fus.Position(1))/(wing.Position(2)-fus.Position(2));
cLE = fus.Position(1);

yLEeq = linspace(0,wing.Position(2),10);
xLEeq = mLE.*yLEeq + cLE;

mTE = ((wing.Position(1)+wing.RootChord)-(fus.Position(1)+fus.Length))/(wing.Position(2)-fus.Position(2));
cTE = fus.Position(1)+fus.Length;

yTEeq = yLEeq;
xTEeq = mTE.*yTEeq + cTE;

[x,y,z] = wing.outerPoints;
[xWSf,yWSf] = wing.Spars(1).getGeometry;
xWSf(:,2) = []; yWSf(:,2) = [];
[xWSr,yWSr] = wing.Spars(2).getGeometry;
xWSr(:,2) = []; yWSr(:,2) = [];

xFSf = [xWSf(2,1); wing.SparPositions(1)*fus.Length + fus.Position(1)];
xFSr = [xWSr(2,1); xWSr(2,1);];
yFSf = [yWSf(2,1); 0];
yFSr = [yWSr(2,1); 0];

NoseX = [fus.NoseLength; fus.NoseLength];
NoseY = [0; 10];

[xint,yint] = polyxpoly(xFSf,yFSf,NoseX,NoseY);

if ~isempty(xint)
    xFSf = [xWSf(2,1); NoseX];
    yFSf = [yWSf(2,1); yint; 0];
end

%% Howe Parameters
So_dash = 2*wing.Area;

Si_dash = 2*trapz(yLEeq,xTEeq-xLEeq);

cko = wing.RootChord;
cki = wing.RootChord;
cr = fus.Length;
tau_ko = wing.Sections(1).TcRatio;
tau_ki = wing.Sections(1).TcRatio;
tau_r = fus.Airfoils(1).TcRatio;

eo = (xWSr(2) - xWSf(2))/wing.RootChord;
ei = (xFSr(end)- xFSf(end)) / fus.Length;

sweepFLE = atand((xLEeq(end)-xLEeq(1))/(yLEeq(end)-yLEeq(1)));

sweepFquart = atand(tand(sweepFLE) - 0.25*cr/yLEeq(end)*(1-cki/cr));
sweepFhalf = atand(tand(sweepFLE) - 0.5*cr/yLEeq(end)*(1-cki/cr));


obj.Controller.getFigure(142);
hold off
plot(x(:,1),y(:,1),'-','color',[230 70 22]/255)
hold on
plot(fus.LEcurve(:,1),fus.LEcurve(:,2),'-','color',[0 166 214]/255)
plot(xFSr,yFSr,'g')
cab = fus.Cabins{1};
plot(fus.NoseLength+[cab.x(1) cab.x cab.x(end)],0.5*[0 cab.w 0],'k--')
plot(fus.TEcurve(:,1),fus.TEcurve(:,2),'-','color',[0 166 214]/255)
plot(x(:,2),y(:,2),'-','color',[230 70 22]/255)
plot(x',y','-','color',[230 70 22]/255)
plot(xWSf,yWSf,'g')
plot(xWSr,yWSr,'g')
plot(xLEeq,yLEeq,'-','color',[230 70 22]/255)
plot(xTEeq,yTEeq,'-','color',[230 70 22]/255)
plot(xFSf,yFSf,'g')
legend('Idealisation','Actual','Spars','Cabin')
axis equal

end
