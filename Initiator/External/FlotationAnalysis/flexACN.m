function [pacn] = flexACN(amass, pmmg, amlg, nw, prsw, y, x, tt, wb)
%FLEXACN calculates ACN values for flexible pavements
%   amass = total ac mass [kg]
%   pmmg = per cent of mass main gear legs
%   amlg = no main gears struts
%   nw = number of wheels per bogie
%   prsw = tyre pressure [kPa]
%   x = wheels x position (lateral) [cm]
%   y = wheels y position (forward) [cm]
%   tt = bogie tyre track [cm]
%   wb = bogie wheel base [cm]
%
%   result is ACN for subgrade category [D C B A]
%
%             Derived from COMFAA 3.0 source code,
%            FAA William J. Hughes Technical Center,
%     http://www.airporttech.tc.faa.gov/naptf/download/index1.asp

% tic

% read input data
xpound = 2.2046225;               % kg to lbs
xinch = 2.54;                     % inch to cm
xpres = 145.0377438;              % MPa to psi

% % example C141-A
% amass = 145152;                   % total ac mass [kg]
% pmmg = 90;                        % per cent of mass on main gear legs
% amlg = 2;                         % no main gear legs
% nw = 4;                           % wheels on main gear
% prsw = 1190;                      % tire pressure [kPa]
% x = [0     82.55    
%      0     82.55];                % wheels x position (lateral) [cm]
% y = [0      0
%      121.92 121.92];              % wheels y position (forward) [cm]
% tt = 41.275;                      % tyre track [cm]
% wb = 121.92;                      % bogie wheel base [cm]

if wb == 0 % only one row of wheels, value of wb is then irrelevant
  wb = 1;
end

if tt == 0 % only one row of wheels, value of tt is then irrelevant
  tt = 1;
end

[~,colmax] = max(max(abs(x)));
[~,rowmax] = max(abs(x(:,colmax)));
maxx = x(rowmax,colmax);

[~,colmax] = max(max(abs(y)));
[~,rowmax] = max(abs(y(:,colmax)));
maxy = y(rowmax,colmax);



% v = cbr / eswl     u = t / sqr(a)    interpolation table below.
load flexUVdata;                     % load data parameters u and v


% read in grid displacement,increment and size for x and y-axis
%                   (card type '5')
%     read(5,940)gx,dgx,xk,gy,dgy,yk
xgridorigin = 0;          % [cm]
ygridorigin = 0;          % [cm]
xgridmax = tt;            % [cm]
ygridmax = wb/2;          % [cm]
xgridlines = 5;           % n.o. grid lines
ygridlines = 5;

% read in number of depths, delta depths
% if not set default will be set
%       (card type '6')
zk = [];                   % number of depths
dz = [];

% xk = 0;  yk = 0;
gx = ygridorigin;  xmax = xgridmax;  xk = xgridlines;
gy = xgridorigin;  ymax = ygridmax;  yk = ygridlines;

dgx = (xmax - gx) / (xk - 1);
dgy = (ymax - gy) / (yk - 1);

% if the number of lines (xk or yk) is not input, set defaults.
if isempty(xk)
  if maxx > xmax
    xmax = maxx;
  end
  gx = 0;
  xk = 10;
  dgx = (xmax - gx) / 2 / (xk - 1);
end

% line 70
if isempty(yk)
  if maxy > ymax
    ymax = maxy;
  end
  gy = 0;
  yk = 10;
  dgy = (ymax - gy) / 2 / (xk - 1);
end

% line 90
kx = xk;      % number grid links
ky = yk;      % number of grid links
if isempty(zk)
  kz = 2;     % default number of depths
else
  kz = zk;    % number of depths
end

% z is the depth of the ith wheel
kzstart = 2;


% process input
wt = amass * 9.815 * 1e-3;        % total ac mass [kN]
tlmg = wt * pmmg * 1e-2;           % weight on main gear [kN]
tlsmg = tlmg / amlg;              % weight on one gear [kN]
wn = nw;                          % # wheels on one gear
tlsw = tlsmg / wn;                % weight on one wheel [kN]
aresw = tlsw * 1e4 / prsw;      % single wheel contact area [cm*cm]
% to check faa constant area method, dc-10-30 example.
% aresw = 331 * xinch * xinch
% prsw = tlsw * 10000 / aresw
resw = sqrt(aresw / pi);          % single wheel contact radius [cm]
pesw = prsw / 1e3;               % tyre pressure [MPa]
carea = resw * resw * pi;         % single wheel contact area [cm*cm]
resw2 = resw * resw;              % single wheel radius squared [cm*cm]
carea = carea / (xinch * xinch);  % single wheel contact area [in*in]
resw2 = resw2 / (xinch * xinch);  % single wheel radius squared [in*in]

prs(1:nw) = prsw;                 % tyre pressure on each wheel [kPa]
pr(1:nw) = pesw;                  % tyre pressure on each wheel [MPa]
rad(1:nw) = resw;                 % tyre radius of each wheel [cm]

% x = x * xinch;                    % [cm] * 2.54
% y = y * xinch;                    % [cm] * 2.54
% 
% gx = gx * xinch;                  % [cm} * 2.54
% dgx = dgx * xinch;                % [cm} * 2.54
% gy = gy * xinch;                  % [cm} * 2.54
% dgy = dgy * xinch;                % [cm} * 2.54
% dz = dz * xinch;                  % [cm] * 2.54

standardcoverages = 1e4;
coverages = standardcoverages;
% alpha factors for # wheels, for 10000 coverages fig A2-4, p. 3-274 icao
b = [0.995 0.9 0.86 0.825 nan 0.72 nan 0.755 nan nan nan 0.722 ...
     nan nan nan 0.705 nan 0.7 nan nan nan nan nan 0689];

scbr = [3 6 10 15]; % CBRs subgrade strength for [ultralow low medium high]

% 25/10/85
%   No. 1
% Part 3.- Pavements 3-285

x = x / xinch;        % [cm]
y = y / xinch;        % [cm]
pr = pr * xpres;      % [psi]
rad = rad / xinch;    % [inch]

gx = gx / xinch;      % [cm]
dgx = dgx /xinch;     % [cm]
gy = gy /xinch;       % [cm]
dgy = dgy / xinch;    % [cm]
resw = resw / xinch;  % [inch]
pesw = pesw * xpres;  % [psi]
dz = dz / xinch;      % [cm]
dpe = 1.5 / (pi * resw * pesw);

inputcbr = [];
if ~isempty(inputcbr)
	ncbrsubgrades = 1;
	scbr(1) = inputcbr;
else
  ncbrsubgrades = 4;
end

% initialise parameters
s = zeros(kx,ky,kz);
sd = zeros(kz,1);
eswl = zeros(1,kz);
ta = zeros(kz,1);
cbr = zeros(kz,1);
peswl = zeros(1,ncbrsubgrades);
pcbr = zeros(1,ncbrsubgrades);
pz = zeros(1,ncbrsubgrades);
pacn = zeros(1,ncbrsubgrades);
acnflex = zeros(1,ncbrsubgrades);
acnflexcbr = zeros(1,ncbrsubgrades);
cbrthickness = zeros(1,ncbrsubgrades);

for icbr = 1:ncbrsubgrades
  
  trgt = scbr(icbr);
  itct = 0;             % initialized for use in sub cvrg.
  y222 = []; x222 = []; y333=[]; x333=[]; % initialized for use in sub cvrg
  % for 't' use two depths - zero and increment. increment will be
  % estimated, and used as the first trial in the iteration.
  
  %  dz = estimate of design depth from abbreviated cbr equation?
  dz = sqrt(carea * pesw / 10 / scbr(icbr));
  % GFH 10-19-09, changed to better approximate the CBR equation. Now 
  % assumes that the ESWL is equal to the individual wheel load times the 
  % number of wheels. Always too high, but close for thick pavements. Also 
  % added the Alpha Factor, which is known by now. May help convergence 
  % with the new Alphas because they curl over at high coverages (thick 
  % pavements), unlike the old ones. Only missing the second term under the
  % square root sign.
  % This would be better but gives different answers under some 
  % circumstances.
  % So not as the standard and not used.
  % DZ = B(1) * Sqr(CAREA * PESW * CDbl(NW) / 8.1 / SCBR(ICBR))
  % SET-UP OF GRID DEPTHS
  
  % z(1) = 0;
  % z2(1) = 0;
  % % for i = 1 to kz
  % for i = kzstart:kz     % 2 to 2
  %   z(i) = z(i - 1) + dz; % z(2)  = 0.0 + dz = dz
  %   z2(i) = z(i) * z(i);  % z2(2) = dz * dz
  % end
  z = 0:dz:(kz-1)*dz;
  z2 = z.^2;
  
  niter = 0;
  iter = true;
  
  while iter
    if niter ~= 0 % else goto line 210
      % line 200
      % branch to here from sub cvrg. new z is computed
      
      % debug.print "number of iterations = "; niter; z(kz)
%       fprintf('niter %d\n',niter);
      z2(kz) = z(kz) * z(kz);   % in cvrg. iterate until converges.
    end
    
    % line 210
    pid40 = 0.0785398163397448;      % variable not used.
    pid20 = 0.15707963267949;          % variable not used.
    pid10 = 0.314159265358979;         % variable not used.
    nintegrate = 10;              % very accurate when = 2.
    % pid = 0.157079633;
    % phi = -0.0785398163;
    pid = pi / 2 / nintegrate;
    phi = -pid / 2;               % angle used in integration
    % phi = -pid
    % set up sin(phi) sq and cos(phi)
    phi = phi+pid : pid : (phi+nintegrate*pid);
    sn2 = sin(phi).^2;            % square of sine of phi
    cs = cos(phi);                % cosine of phi

    % for i = 1:nintegrate % 10
    %   phi = phi + pid;      % pid = pi / (2 * nintegrate)   pi/20
    %   sine = sin(phi);      % angles over one half of a quadrant (pi / 2)
    %   sn2(i) = sine * sine; % for deflection integration
    %   cs(i) = cos(phi);
    % end


    % 25/10/85
    % no. 1
    % 3-286 aerodrome design manual
    
    
    % set-up radii squared
    % for i = 1:nw
    %   rad2(i) = rad(i) * rad(i);
    % end
    rad2 = rad.^2;
    
    % set-up x-coords for grid
    % xg(1) = gx;
    % for i = 2:kx
    %   xg(i) = xg(i - 1) + dgx;
    % end
    xg = gx : dgx : (kx-1) * dgx;
    
    % set-up y-coords for grid
    yg = gy : dgy : (ky-1) * dgy;
    % yg(1) = gy;
    % for i = 2:ky
    %   yg(i) = yg(i - 1) + dgy;
    % end
    %                                    **********************************
    for i = 1:ky       % loop over y grid points.
      % doevents
      yi = yg(i);          % y grid coordinate.
      for j = 1:kx     % loop over x grid points.
        xj = xg(j);        % x grid coordinate.
        % for k = 1 to kz   % loop over depths.
        for k = 1:kz   % loop over depths. k = 1:kzstart
          z2k = z2(k);     % z2(1) = 0.0; z2(2) = dz * dz
          ss = 0;
          for l = 1:nw     % loop over wheels on one gear.
            rad2l = rad2(l);   % tire contact radius squared.
            radl = rad(l);     % tire contact radius.
            prl = pr(l);       % tire contact pressure.
            sjik = 0;
            xlg = x(l) - xj; % x distance from wheel to grid point.
            r2 = xlg * xlg;
            ylg = y(l) - yi; % y distance from wheel to grid point.
            r2 = ylg * ylg + r2;
            r = sqrt(r2); % (norm) distance from wheel to grid point.
            if (r - radl) < 0 % else goto 290 % 260,260,290
              % sum displacement due to one wheel rad. greater than r
              for m = 1:nintegrate %10      % grid inside contact area.
                sar = sqrt(rad2l - r2 * sn2(m)); % deflection times a
                rc = r * cs(m);              % constant at an arbitrary
                erp = rc + sar;              % point in a bousinesq
                erp2 = erp * erp;            % half space with circular
                erm = sar - rc;              % load. computed directly
                erm2 = erm * erm;            % from elliptic integrals.
                dw2 = 0;
                dw1 = sqrt(erp2 + z2k);
                if (dw1 ~= 0) % else goto 270
                  dw2 = erp2 / dw1;
                end
                dw3 = 0; % line 270
                dw1 = sqrt(erm2 + z2k);
                if dw1 ~= 0 % else goto 280
                  dw3 = erm2 / dw1;
                end
                sjik = sjik + (dw2 + dw3) * pid; % line 280
              end
              % goto 310
              % % % doevents
              % % % if stopcomputation then
              % % %   stopcomputation = false;
              % % %   goto 4500;
              % % % end
              % sum displacement due to one wheel rad. less than r
            else
              for m = 1:nintegrate %10
                % bousinesq half-space: sar = sqrt(r2-rad2l*sn2(m))
                % again, but grid: ac = radl*cs(m)
                % spa = point outside tire
                % contact area = (ac + sar) ^2
                sjik = sjik + radl*cs(m) / sqrt(r2-rad2l*sn2(m)) * ...
                  ((radl*cs(m) + sqrt(r2-rad2l*sn2(m))) ^2 / ...
                  sqrt((radl*cs(m) + sqrt(r2-rad2l*sn2(m))) ^2 ...
                  + z2k) - (sqrt(r2-rad2l*sn2(m)) - radl*cs(m)) ^2 / ...
                  sqrt((sqrt(r2-rad2l*sn2(m)) - radl*cs(m)) ^2 + z2k)) * pid;
              end
            end

            % 25/10/85
            % no 1
            % part 3.- pavements                         3-287

            sjik = sjik * prl; % line 310
            ss = ss + sjik;
          end
          % line 340             % l, wheel no.
          s(j, i, k) = ss; % deflection, grid points j, i, and depth k.
        end          % k, z
      end          % j, x
    end          % i, y % line 370
    
    % *******************************
    % for iz = 1 to kz             
    % now find maximum over all points.
%     [~,izm] = max(max(max(s)));
%     [~,iym2] = max(max(s(:,:,izm)));
%     [~,ixm2] = max(s(:,iym2,izm));
%     sd(izm, 1) = s(ixm2,iym2,izm);
    
    for iz = 1:kz             % now find maximum over all points kzstart:kz
      emax = -9.999999e-39;
      for ix = 1:kx
        for iy = 1:ky
          if (s(ix, iy, iz) - emax) > 0 % 390,390,380
            emax = s(ix, iy, iz);
            ixm = ix;
            iym = iy;
            sd(iz, 1) = s(ix, iy, iz); % maximum deflection at depth iz.
          end
        end
      end
      s(ixm, iym, iz) = 9.999999e-39;
    end

    % calculate equiv. double wheel load
    % for i = 1 to kz
    for i = 1:kz % kzstart:kz
      % this eswl is not the acn dswl. only used to find pavement thickness
      eswl(i) = sd(i, 1) * sqrt(resw2 + z2(i)); % bous. for pt under center
    end
    srarea = sqrt(carea); % eswl and a/c double wheel areas the same.
    ks = 2;
    % for j = 1 to kz
    for j = 1:kz % kzstart:kz
%       fprintf('j: %d\n',j);
      ta(j, 1) = z(j) / b(nw);   % from t = alpha * f(cbr, eswl, a)
      v1 = ta(j, 1) / srarea;   % t(equiv) / sqrt(a)
      % debug.print "j = "; j; z(j); b(1); ta(j, 1); carea; prsw
      if (v1 == 0) % else goto 420
        cbr(j, 1) = u(1) * (eswl(j) / carea);
        % goto 470
      else
        % line 420
        % for k = ks to 170           % find operating point on curve.
        k_p = [];
        for k = ks:180           % find operating pt on curve. gfh 09/10/09.
          if (v(k) > v1) % then goto line 450
            k_p = k;
%             fprintf('found k_p %d\n',k_p);
            break
          end
        end
        % debug.print "***** thickness value considered exceeds limits of ...
        %   curve *****  " & frmgear.lstlibfile.text; v1; (eswl(j) / carea)
        % goto 4500 % gfh 09-10-09.
        if isempty(k_p)
          fprintf('* thickness value considered exceeds limits of curve\n');
          % break
          % go to 4500
          cbr(j, 1) = u(180) * (eswl(j) / carea); % gfh 09-10-09.
          % goto 470 % gfh 09-10-09.
        else
          k = k_p;
          % line 450
          ul = log10(u(k - 1)) ...
            - ((v1 - v(k - 1)) * (log10(u(k - 1)) - log10(u(k)))) ...
              / (v(k) - v(k - 1)); % interpolate .
          % if ul > 300 then % for checking.
          %  dtemp = 1 / 0#
          % end if
          % gfh 10-19-09, seems to recover ok. also converges better since 
          % the initial thickness dz above was changed. changed back because 
          % not standard.
          % the following is not standard, but avoids overflow so cannot be
          % checked against the standard and is therefore ok.
          if ul > 300
            ul = 300;
          end
          u1 = 10^ul;
          cbr(j, 1) = u1 * (eswl(j) / carea); % and solve for cbr.
          fctn = cbr(j, 1); % check if computed cbr same as pavement cbr.
          %debug.print using "####.### "; iter; fctn; trgt; z(kz); mode; itct
          % call flexCvrg(iter, fctn, trgt, z(kz), mode, itct)
          [iter,itct,z(kz),y222,x222,y333,x333] = ...
            flexCvrg(fctn, trgt, z(kz), y222, x222, y333, x333, itct);
        end
        if iter
          % break the for loop and iterate
          break
          % if iter = true then goto 200   % not converged.
        else
          % success, cbr from curve is same as target cbr.
          ks = k;
%           fprintf('iter false ks %d \n',ks);
          % end iteration
        end
      end
      % line 470
      if ~iter
%         fprintf('%d stop while\n',j);
      end
    end
    niter = niter + 1;
    % jump to 200 for next iteration

  end
  % ************ print page 3    % all done. calculate acn.
  acn = (z(kz) * 2.54) * (z(kz) * 2.54) / 1000 / (0.878 / fctn - 0.01249);
  % if icbr = 2 then acn = (z(kz) * 2.54) ...
  %                         * (z(kz) * 2.54) / (37.47 * 2.54 * 0.1) ^ 2;
  % for i = 1 to kz
  % 
  % 25/10/85
  % no. 1
  % 3-288                                   aerodrome design manual

  % for i = kzstart:kz
  %   eswl(i) = eswl(i) / xpound;
  %   z(i) = z(i) * xinch;
  % end
  eswl = eswl ./ xpound;  % [kg]
  z = z .* xinch;         % [cm]
  % output format the same as the icao program in following statements.
  % debug.print : debug.print
  % debug.print "                cbr        -t-"
  % debug.print "    eswl passes depth      acn    2*eswl/1000   ratio"
  % debug.print using "     kg   #,###,###       cm"; ncc(1)
  % debug.print
  % for i = 1 to kz
  %   debug.print using "#,###,###  #,###.##   #,###.##"; eswl(1); ...
  %      cbr(1, 1); z(1)
  %   debug.print eswl(2); cbr(2, 1); z(2); acn
  %   debug.print "area, pressure "; carea; pesw
  % next i
  % temp = eswl(2) * 2 / 1000
  % debug.print using "the acn for a subgrade cbr of ##.# is ###.##"; 
  %   trgt; acn
  % save results for printing later.
  peswl(icbr) = eswl(2);
  pcbr(icbr) = cbr(2, 1);
  pz(icbr) = z(2);
  if coverages == standardcoverages && isempty(inputcbr)
    pacn(icbr) = acn;
  else
    pacn(icbr) = acn; %0
  end
  acnflex(icbr) = pacn(icbr);
  acnflexcbr(icbr) = pcbr(icbr);
  cbrthickness(icbr) = z(2) / xinch;
  alphafactor = b(nw);
  % % % if icbr = 1 then call writeparmgrid
  % % % call writeoutputgrid
end
% line 4500
% pacn % result


% toc