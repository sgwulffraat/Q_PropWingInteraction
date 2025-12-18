% Tyre model equations 
%  sources: - MF-Tyre/MF-Swift 6.1.2 Equation manual TNO 2010
%           - Tire and vehicle dynamics, Pacejka H., 2012 3rd edition, ch. 4.3 and app. 3

% input longitudinal/lateral slip (alpha,kappa), wheel camber (gamma) and
% vertical force (Fz)
Vcx = 1e-6; % forward velocity component at contact center C
timesteps = 100;
% for i = 1:9

alpha = -pi:pi/timesteps:pi;% -pi:pi/timesteps:pi %   0/180*pi;
alphastar = tan(alpha) * sign(Vcx);
Vcy = -alphastar * abs(Vcx); % eq. 4.E3
alphaM = alpha;
kappa = 0 / abs(Vcx); % slip ratio -1:0.01:1;
gamma = 0/180*pi;
gammastar = sin(gamma);
phit = -1.5;%0:0.01:6.5; % turn slip a*phit = -a/R 
Vc = sqrt(Vcx^2 + Vcy.^2); % velocity at contact center C
Vcp = Vc + 0.1e-8;
cosalphap = Vcx./Vcp; % eq 4.E6
psidot = -phit * Vcp;
Vsx = -kappa * abs(Vcx); % eq. 2.11
Vsy = -tan(alpha) * Vcx; % eq. 2.12
Vs = sqrt(Vsx.^2 + Vsy.^2);
Vr = Vcx - Vsx; % forward rolling speed

% rho = (40/2-16.65)*0.0254; % z deflection
% rhodot = 0; % z velocity

% -- default parameters Longitudinal force Fx --
PDXP1 = 0; PDXP2 = 0; PDXP3 = 0;
PHX1 = 0; PHX2 = 0;
PVX1 = 0; PVX2 = 0;
Ppx3 = 0; Ppx4 = 0;
PDx3 = 0;
PCX1 = 1.6;
PEX1 = 0; PEX2 = 0; PEX3 = 0; PEX4 = 0;
PKX2 = 0; PKX3 = 0;
Ppx1 = 0; Ppx2 = 0;
RHX1 = 0;
RBX1 = 8.3; RBX2 = 5; RBX3 = 0;
RCX1 = 0.9;
rEx1 = 0; rEx2 = 0;

% -- scaling factors --
lambdaHx = 1;
lambdaVx = 1;
lambdamux = 1;
lambdaCx = 1;
lambdaEx = 1;
lambdaKxkappa = 1;
lambdaxa = 1;

% -- default parameters lateral force Fy --
Ppy1 = 0; Ppy2 = 0;
PKY3 = 0; PKY4 = 2; PKY5 = 0; PKY6 = 0; PKY7 = 0;
Ppy5 = 0;
PHY1 = 0; PHY2 = 0;
PVY1 = 0; PVY2 = 0; PVY3 = 0; PVY4 = 0;
Ppy3 = 0; Ppy4 = 0;
PDY3 = 0;
PCY1 = 1.3;
PEY1 = 0; PEY2 = 0; PEY3 = 0; PEY4 = 0; PEy5 = 0;
PHYP1 = 1; PHYP2 = 0.15; PHYP3 = 0; PHYP4 = -4;
PDYP1 = 0; PDYP2 = 0; PDYP3 = 0; PDYP4 = 0;
PKYP1 = 0;
RVY1 = 0; RVY2 = 0; RVY3 = 0; RVY4 = 0; RVY5 = 0; RVY6 = 0;
RHY1 = 0; rHy2 = 0;
RBY1 = 4.9; RBY2 = 2.2;
RBY3 = 0; RBY4 = 0;
RCY1 = 1;
rEy1 = 0; rEy2 = 0;

% -- scaling factor --
lamdaKyalpha = 1;
lambdaKygamma = 1;
lambdaHy = 1;
lambdaVy = 1;
lambdamuy = 1;
lambdaCy = 1;
lambdaEy = 1;
lambdaVykappa = 1;
lambdaykappa = 1;

% -- default parameters Moments Mx My Mz  --
Qsx1 = 0; Qsx2 = 0; Qsx3 = 0; Qsx4 = 0; Qsx5 = 0; Qsx6 = 0; Qsx7 = 0; Qsx8 = 0;
Qsx9 = 0; Qsx10 = 0; Qsx11 = 0;
Qsy2 = 0; Qsy3 = 0; Qsy4 = 0; Qsy5 = 0; Qsy6 = 0; Qsy7 = 1; Qsy8 = 1;
QHZ1 = 0; QHZ2 = 0; QHZ3 = 0; QHZ4 = 0;
Ppmx1 = 0;
SSZ1 = 0; SSZ2 = 0; SSZ3 = 0; SSZ4 = 0;
QBZ2 = 0; QBZ3 = 0; QBZ4 = 0; QBZ5 = 0; QBZ6 = 0;
QDZ2 = 0; QDZ3 = 0; QDZ4 = 0;
QEZ1 = 0; QEZ2 = 0; QEZ3 = 0; QEZ4 = 0; QEZ5 = 0;
QDZ6 = 0; QDZ7 = 0; QDZ8 = 0; QDZ9 = 0; QDZ10 = 0; QDZ11 = 0;
Ppz1 = 0; Ppz2 = 0;
QBZ9 = 0; QBZ10 = 0;
QDRP1 = 1;
QDRP2 = 0;
QDTP1 = 0;
QBRP1 = 0;
QCRP1 = 0; QCRP2 = 0;
PECP1 = 0;
PECP2 = 0;

% -- scaling factors --
lambdaMx = 1;
lambdaVMx = 1;
lambdaMy = 1;
lambdaKyalpha = 1;
lambdat = 1;
lambdaMr = 1;
lambdas = 1;
lambdaKzgamma = 1;
lambdaMphi = 1;

% load TNO B737 aircraft tyre data
TNO_aircraft_H40x14
% reftyre


% rho deflection rhodot velocity
Fz = FNOMIN;%VERTICAL_STIFFNESS*rho + VERTICAL_DAMPING*rhodot;

R0 = UNLOADED_RADIUS;
RE = R0; % effective rolling radius
omega = Vr*RE; % wheel speed of revolution
Fz0 = FNOMIN;
lambdaFz0 = 1;
Fz0p = lambdaFz0 * Fz0;
dfz = (Fz - Fz0p)/Fz0p;
dpi = (INFLPRES - NOMPRES)/NOMPRES;

epsilongamma = PECP1 * (1 + PECP2*dfz);  % camber reduction factor (assuming truck value)
phi = phit -1./Vcp *(-(1-epsilongamma)*omega*sin(gamma)); % total tire spin


%Fx(kappa,alpha,gamma,Fz)
%Fy(kappa,alpha,gamma,Fz)
%Mz(kappa,alpha,gamma,Fz)

Vref = LONGVL;
lambdamuV = 0;
lambdamuxstar = lambdamux ./ (1+lambdamuV*Vs./Vref); % eq. 4.E7
lambdamuystar = lambdamuy ./ (1+lambdamuV*Vs./Vref);
Amu = 10; % using suggestion
lambdamuxp = Amu*lambdamuxstar ./ (1 + (Amu-1)*lambdamuxstar); % eq. 4.E8
lambdamuyp = Amu*lambdamuystar ./ (1 + (Amu-1)*lambdamuystar);


% --- Longitudinal force Fx ---

% -- equations --
% turn slip (when not used zeta1 = 1)
Bxphi = PDXP1 * (1 + PDXP2*dfz)*cos(atan(PDXP3*kappa));
zeta1 = cos(atan(Bxphi*R0.*phi));

% pure slip
SHx = (PHX1 + PHX2*dfz)*lambdaHx;
SVx = Fz*(PVX1 + PVX2*dfz)*lambdaVx*lambdamuxp.*zeta1;
kappax = kappa+SHx;
mux = (PDX1 + PDX2*dfz)*(1+Ppx3*dpi+Ppx4*dpi^2)*(1-PDx3*gamma^2)*lambdamuxstar;
Cx = PCX1 * lambdaCx;
Dx = mux.*Fz.*zeta1;
Ex = (PEX1 + PEX2*dfz + PEX3*dfz^2)*(1-PEX4*sign(kappax))*lambdaEx;
Kxkappa = Fz*(PKX1 + PKX2*dfz)*exp(PKX3*dfz)*(1 + Ppx1*dpi + Ppx2*dpi^2)*lambdaKxkappa;
epsilonx = 1e-6;
Bx = Kxkappa ./ (Cx.*Dx + epsilonx);

% combined slip (when not used Gxalpha=1)
SHxalpha = RHX1;
alphas = alphastar + SHxalpha;
Bxalpha = (RBX1 + RBX3*gammastar^2) * cos(atan(RBX2*kappa))*lambdaxa;
Cxalpha = RCX1;
Exalpha = rEx1 + rEx2 * dfz;
Gxalpha0 = cos(Cxalpha * atan(Bxalpha.*SHxalpha-Exalpha*(Bxalpha.*SHxalpha-atan(Bxalpha.*SHxalpha))));
Gxalpha  = cos(Cxalpha * atan(Bxalpha.*alphas-Exalpha*(Bxalpha.*alphas-atan(Bxalpha.*alphas)))) / Gxalpha0;

% longitudinal force Fx
Fx0 = Dx .* sin(Cx*atan(Bx.*kappax - Ex.*(Bx.*kappax - atan(Bx.*kappax)))) + SVx;
Fx = Gxalpha .* Fx0;  % eq 4.49


% --- lateral force Fy ---

% turn slip, when not used zeta0,zeta2-4 = 1
CHyphi = PHYP1;
DHyphi = (PHYP2 + PHYP3*dfz) * sign(Vcx);
EHyphi = PHYP4;
Kyalpha0 = PKY1*Fz0p*(1 + Ppy1*dpi)*sin(PKY4*atan(Fz/(PKY2*Fz0p*(1 + Ppy2*dpi)))) * lamdaKyalpha;
Kygamma0 = Fz*(PKY6 + PKY7*dfz)*(1 + Ppy5*dpi)*lambdaKygamma;
KyRphi0 = Kygamma0 / (1-epsilongamma);
epsilonK = 1e-3;
Kyalpha0p = Kyalpha0 + epsilonK;
BHyphi = KyRphi0 / (CHyphi * DHyphi * Kyalpha0);
SHyphi = DHyphi * sin(CHyphi*atan(BHyphi*R0*phi - EHyphi*(BHyphi*R0*phi - atan(BHyphi*R0*phi)))) * sign(Vcx);
Byphi = PDYP1*(1 + PDYP2*dfz)*cos(atan(PDYP3*tan(alpha)));
zeta0 = 1;
zeta2 = cos(atan(Byphi.*(R0*abs(phi) + PDYP4*sqrt(R0*abs(phi)))));
zeta3 = cos(atan(PKYP1*R0^2*phi.^2));
Kyalpha = PKY1*Fz0p*(1 + Ppy1*dpi)*(1-PKY3*abs(gammastar))...
  *sin(PKY4*atan((Fz/Fz0p)/((PKY2 + PKY5*gammastar^2)*(1 + Ppy2*dpi)))) *zeta3*lamdaKyalpha;
SVygamma = Fz*(PVY3 + PVY4*dfz)*gammastar*lambdaKygamma*lambdamuyp.*zeta2;
Kyalphap = Kyalpha + epsilonK;
zeta4 = 1 + SHyphi - SVygamma/Kyalphap;

% pure slip: MF-Tyre
SVy = Fz*(PVY1 + PVY2*dfz)*lambdaVy*lambdamuyp.*zeta2 + SVygamma;
SHy = (PHY1 + PHY2 * dfz)*lambdaHy + (Kygamma0*gammastar-SVygamma) / ...
  (Kyalpha + epsilonK) * zeta0 + zeta4 - 1; % eq 4.E27
alphay = alphastar + SHy; % eq 4.E20
muy = (PDY1+PDY2*dfz)*(1+Ppy3*dpi+Ppy4*dpi^2)*(1-PDY3*gammastar^2)*lambdamuystar;
Cy = PCY1 * lambdaCy;
Dy = muy * Fz .* zeta2;
Ey = (PEY1 + PEY2*dfz)*(1 + PEy5*gammastar^2 - (PEY3 + PEY4*gammastar)*sign(alphay))*lambdaEy;
epsilony = 1e-3;
By = Kyalpha ./ (Cy*Dy + epsilony);
% eq 4.49
Fy0 = Dy .* sin(Cy*atan(By.*alphay - Ey.*(By.*alphay - atan(By.*alphay)))) + SVy;

% combined slip (all models), when not used (SVykappa = 0, Gykappa = 1)
% braking induced plysteer
DVykappa = muy*Fz*(RVY1 + RVY2*dfz + RVY3*gammastar).*cos(atan(RVY4.*alphastar)).*zeta2;
SVykappa = DVykappa.*sin(RVY5*atan(RVY6.*kappa))*lambdaVykappa;
% weighting function
SHykappa = RHY1 + rHy2*dfz;
kappas = kappa + SHykappa;
Bykappa = (RBY1 + RBY4*gammastar^2)*cos(atan(RBY2*(alphastar - RBY3)))*lambdaykappa;
Cykappa = RCY1;
Eykappa = rEy1 + rEy2*dfz;
Gykappa0 = cos(Cykappa*atan(Bykappa*SHykappa - Eykappa*(Bykappa*SHykappa - atan(Bykappa*SHykappa))));
Gykappa  = cos(Cykappa*atan(Bykappa.*kappas - Eykappa*(Bykappa.*kappas - atan(Bykappa.*kappas)))) / Gykappa0;


Fy = Gykappa.*Fy0 + SVykappa;

% -- Moments Mx My Mz ---

% Overturning moment Mx
Mx = R0*Fz * (Qsx1*lambdaVMx - Qsx2*gamma*(1 + Ppmx1*dpi) + Qsx3.*Fy/Fz0 + ...
  Qsx4*cos(Qsx5*atan((Qsx6*Fz/Fz0)^2))*sin(Qsx7*gamma+Qsx8*atan(Qsx9.*Fy/Fz0)) + Qsx10*atan(Qsx11*Fz/Fz0)*gamma) *lambdaMx;

% Rolling resistance moment My
My = Fz*R0 * (QSY1 + Qsy2*Fx/Fz0 + Qsy3*abs(Vcx/Vref) + Qsy4*(Vcx/Vref)^4 + ...
  (Qsy5 + Qsy6*Fz/Fz0)*gamma^2) * ((Fz/Fz0)^Qsy7*(INFLPRES/NOMPRES)^Qsy8) *lambdaMy;


% self aligning moment Mz

% variables at gamma = phit = 0
muy = (PDY1+PDY2*dfz)*(1+Ppy3*dpi+Ppy4*dpi^2)*lambdamuy;
Dy = muy * Fz * 1;
Kyalpha00 = PKY1*Fz0p*(1 + Ppy1*dpi)*sin(PKY4*atan((Fz/Fz0p)/((PKY2)*(1 + Ppy2*dpi)))) * lamdaKyalpha;
SHy = (PHY1 + PHY2 * dfz)*lambdaHy + -SVygamma / ...
  (Kyalpha + epsilonK) * zeta0; % eq 4.E27, zeta4=1
alphay = alphastar + SHy; % eq 4.E20
Ey = (PEY1 + PEY2*dfz)*(1 - PEY3*sign(alphay))*lambdaEy;
SVy = Fz*(PVY1 + PVY2*dfz)*lambdaVy*lambdamuy;
By = Kyalpha00 ./ (Cy*Dy + epsilony);
% end variables at gamma = phit = 0

Fy00 = Dy .* sin(Cy*atan(By.*alphay - Ey.*(By.*alphay - atan(By.*alphay)))) + SVy;

SHt = QHZ1 + QHZ2*dfz + (QHZ3 + QHZ4*dfz)*gammastar;
alphat = alphastar + SHt;
% SHy only for Mz alpha
SHf = SHy + SVy./Kyalphap;
alphar = alphastar + SHf;

% turn slip, when not used zeta5-8 = 1
epsilonr = 1e-3;
Mzphiinf = QCRP1*muy*R0*Fz*sqrt(Fz/Fz0p)*lambdaMphi;
Gykappakappa  = cos(Cykappa*atan(Bykappa.*kappa - Eykappa*(Bykappa.*kappa - atan(Bykappa.*kappa)))) / Gykappa0;
Mzphi90 = Mzphiinf * 2/pi*atan(QCRP2*R0*abs(phit)).*Gykappakappa;
Kzgammar0 = Fz*R0*(QDZ8 + QDZ9*dfz + (QDZ10 + QDZ11*dfz)*abs(gamma))*lambdaKzgamma;
CDrphi = QDRP1;
DDrphi = Mzphiinf / sin(0.5*pi*CDrphi);
BDrphi = Kzgammar0 ./ (CDrphi*DDrphi*(1-epsilongamma) + epsilonr);
EDrphi = QDRP2;
Drphi = DDrphi.*sin(CDrphi*atan(BDrphi*R0.*phi - EDrphi*(BDrphi*R0.*phi - atan(BDrphi*R0.*phi))));

zeta5 = cos(atan(QDTP1*R0*phi));
zeta6 = cos(atan(QBRP1*R0*phi));
zeta7 = 2/pi*(acos(Mzphi90./(abs(Drphi) + epsilonr)));
zeta8 = 1 + Drphi;

Bt = (QBZ1 + QBZ2*dfz + QBZ3*dfz^2)*(1 + QBZ5*abs(gammastar) + QBZ6*gammastar^2)*lambdaKyalpha./lambdamuystar;
Ct = QCZ1;
Dt0 = Fz * R0/Fz0p * (QDZ1 + QDZ2*dfz)*(1 - Ppz1*dpi)*lambdat * sign(Vcx);
Dt = Dt0 * (1 + QDZ3*abs(gammastar) + QDZ4*gammastar^2)*zeta5;
Et = (QEZ1 + QEZ2*dfz + QEZ3*dfz^2)*(1 + (QEZ4 + QEZ5*gammastar)*(2/pi)*atan(Bt.*Ct.*alphat));

t0 = Dt.*cos(Ct*atan(Bt.*alphat - Et.*(Bt.*alphat - atan(Bt.*alphat)))) .* cosalphap;
Mz0p = -t0 .* Fy00;

Br = (QBZ9*lambdaKyalpha./lambdamuystar + QBZ10*By*Cy).*zeta6;
Cr = zeta7;
Dr = Fz*R0 *((QDZ6 + QDZ7*dfz)*lambdaMr*zeta2 + ((QDZ8 + QDZ9*dfz) * (1 + Ppz2*dpi) ...
  + (QDZ10 + QDZ11*dfz)*abs(gammastar))*gammastar*lambdaKzgamma*zeta0).*lambdamuystar*sign(Vcx).*cosalphap + zeta8 - 1;

Mzr0 = Dr.*cos(Cr.*atan(Br.*alphar)) .* cosalphap;
Mz0 = Mz0p + Mzr0;

Kzalpha0 = Dt0 * Kyalpha00;
Kzgamma0 = Fz*R0*(QDZ8 + QDZ9*dfz)*(1+Ppz2*dpi)*lambdaKzgamma*lambdamuystar - Dt0*Kygamma0;


% combined slip (pure slip alphateq =alphat, alphareq = alphar, s = 0)
alphateq = sqrt(alphat.^2 + (Kxkappa./Kyalphap).^2.*kappa.^2) .* sign(alphat);
alphareq = sqrt(alphar.^2 + (Kxkappa./Kyalphap).^2.*kappa.^2) .* sign(alphar);
S = R0*(SSZ1 + SSZ2.*Fy/Fz0p + (SSZ3 + SSZ4*dfz)*gammastar)*lambdas;

% pneumatic trail t
t = Dt.*cos(Ct*atan(Bt.*alphateq - Et.*(Bt.*alphateq - atan(Bt.*alphateq)))) .* cosalphap;


% residual moment Mzr
Mzr = Dr.*cos(Cr.*atan(Br.*alphareq));

% variables at gamma=phit=0
Bykappa = RBY1*cos(atan(RBY2*(alphastar - RBY3)))*lambdaykappa;
Gykappa0  = cos(Cykappa*atan(Bykappa*SHykappa - Eykappa*(Bykappa*SHykappa - atan(Bykappa*SHykappa))));
% end variables at gamma=phit=0
Gykappa00 = cos(Cykappa*atan(Bykappa.*kappas - Eykappa*(Bykappa.*kappas - atan(Bykappa.*kappas)))) / Gykappa0;
Fyp = Gykappa00 .* Fy00;
Mzp = -t .* Fyp;
Mz = Mzp + Mzr + S.*Fx;

% figure(1)
% hold on
% plot(Fx,Mz)
% grid on;
% axis([-3500 3500 -275 275])
% xlabel('F_x [N]')
% ylabel('M_z [Nm]')
% text(2300,280,'\gamma = 8^{\circ}')
% text(2300,240,'\phi_t = 0')
% figure(2)
% hold on
% plot(alpha/pi*180,Fy)
% grid on;
% axis([-20 20 -3500 3500])
% xlabel('\alpha [deg]')
% ylabel('F_y [N]')
figure(3)
hold on;
plot(alpha/pi*180,Mz)
grid on;
axis([-20 20 -5000 5000])
xlabel('\alpha [deg]')
ylabel('M_z [Nm]')
% figure(4)
% hold on
% plot(Fx,Fy)
% grid on;
% axis([-3500 3500 -2000 4000])
% xlabel('F_x [N]')
% ylabel('F_y [N]')
% figure(5)
% hold on
% plot(phit,Fy)
% grid on;
% axis([0 6.5 -2500 3500])
% xlabel('a\phi_t = -a/R')
% ylabel('F_y [N]')
% figure(6)
% hold on
% plot(phit,Mz)
% grid on;
% axis([0 6.5 -100 200])
% xlabel('a\phi_t = -a/R')
% ylabel('M_z [Nm]')

% end