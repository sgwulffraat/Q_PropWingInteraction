function [acnout] = rigidACN(amass, pmmg, amlg, nw, prsw, y, x)
%RIGIDACN calculates ACN for a rigid pavements
%   same variables as for flexACN
%   x = wheels x position (lateral) [cm]
%   y = wheels y position (forward) [cm]
%
%   result is ACN for subgrade category [D C B A]
%
%             Derived from COMFAA 3.0 source code,
%            FAA William J. Hughes Technical Center,
%     http://www.airporttech.tc.faa.gov/naptf/download/index1.asp

% tic
% mode 2 = pavement evaluation, for existing pavement, thickness and
% subgrade strength known, the max stress for specified loading condition
% is calculated. The mode is used by designer to determine if existing
% pavement is good enough for operation of a particular aircraft
%
% mode 5 = find the required concrete thickness for the input subgrade and
% 2.75 MPa concrete stress using an iteration
%
% mode 6 = find the the ACN values for the standard subgrade categories
% also finds the required thickness for standard subgrade categories and
% the standard concrete stress of 2.75 MPa.
mode = 6; % compute ACN
if mode == 6
  acn_mode_true = 1;
else
  acn_mode_true = 0;
end

% xpound = 2.2046225;               % kg to lbs
xinch = 2.54;                     % inch to cm
xpres = 145.0377438;              % MPa to psi
% jbs = 0;                        % jobs
% units kg, cm, degrees

% % input
% % example B-747
% amass = 352893;                   % total ac mass [kg]
% pmmg = 94.4;                      % per cent of mass on main gear legs
% amlg = 4;                         % no main gear legs
% nw = 4;                           % wheels on main gear
% prsw = 1370;                      % tire pressure [kPa]
% x = [0     147.32    
%      0     147.32];               % wheels x position (lateral) [cm]
% y = [0      0
%      111.76 111.76];              % wheels y position (forward) [cm]
% tt = 73.66;                       % tyre track [cm]
% % ts = 214.06;                    % gear track? [cm]
% wb = 111.76;                      % gear wheel base [cm]

startwheelindex = [];             % optional setting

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
% % ts = 214.06;                    % gear track? [cm]
% wb = 121.92;                      % gear wheel base [cm]
% startwheelindex = [];             % optional setting

% line 102

% input subgrade modulus k, only required if mode ~= 6
inputkvalue = 80; % [];

% rigid cut off values can be increased if inconsistent ACN is calculated
% C-17 requires cutoff value higher than 3
% DC-10-30 requirs cutoff 1.23 (see manual Comfaa)
rigidcutoff = 3; % default 3

% read rigid input data
% subki = [20 25 40 60 80 120 150];  % not used

d = 60;   % 60 slab thickness [cm]

modi = mode;
if modi > 4 
  mode = 2;
end

m = int8(nw);
xrigid = y; % x and y are defined differently from flexACN
yrigid = x;

% set origin at first index in wheel arrays
% call rigidFindStartWheel
[xrigid, yrigid] = rigidFindStartWheel(xrigid, yrigid, m, startwheelindex);
x = xrigid;     % [cm]
y = yrigid;
% x = xrigid .* xinch; % reordered wheels x position (lateral) [cm * 2.54]
% y = yrigid .* xinch; % reordered wheels y position (forward) [cm * 2.54]

% process input
wt = amass * 9.815 / 1e3;         % total ac mass [kN]
tlmg = wt * pmmg / 1e2;           % weight on main gear [kN]
tlsmg = tlmg / amlg;              % weight on one gear [kN]
wm = nw;                          % # wheels on one gear
tlsw = tlsmg / wm;                % weight on one wheel [kN]
area = tlsw * 1e4 / prsw;         % single wheel contact area [cm*cm]
q = prsw / 1e3;                   % [MPa]

area = area / (xinch^2);          % [inch^2]
q = q * xpres;                    % tyre pressure [psi]

% convert back to inches for compatibility with ICAO program
x = x ./ xinch;                   % wheels position [inch]
y = y ./ xinch;

% call readrigidinputdata(fileerror)

% call rsubk(subk, subko)
% set standard subbrades - ultra low, low, medium, and strong.
if modi == 6
  acnk = [73.679 147.36 294.72 552.58];
end
% if (modi = 6) then acnk(1) = 73.679
% if (modi = 6) then acnk(2) = 147.36
% if (modi = 6) then acnk(3) = 294.72
% if (modi = 6) then acnk(4) = 552.58

% set up counter and loop for standard acn/pcn subgrades.
isub = 0;


nwheelsforcut = zeros(4,1);
beta = zeros(m,1);
nwheelsforstress = zeros(4,1);
a = zeros(14,1);
b = zeros(14,1);
xu = zeros(m,1);
dfwhl = zeros(m,1);
f = zeros(4,3);
dcount = zeros(m,1);
idcode = zeros(m,1);
dout = zeros(m,1);
xlout = zeros(m,1);
strsout = zeros(m,1);
acnout = zeros(4,1);
acnrigid = zeros(4,1);
acnrigidk = zeros(4,1);
st = zeros(8,1);
dx = zeros(8,1);
rigidthickness = zeros(m,1);
rigidstress = zeros(m,1);
iterations = zeros(4,1);

counter = 1;
while counter % line 1117
  gt1117_set = 0;
  
  isub = isub + 1;
  if (isub > 4) % then goto 350
    break % break counter loop and goto end of file
  end
  
  % gfh 01/28/08. allows use of interior stress for design
  if ~acn_mode_true
    if isub > 1 % then goto 350
     break % break counter loop and goto end of file
    end
    acnk(isub) = inputkvalue;
    subk = acnk(isub);
  end
  if modi == 6
    subk = acnk(isub);
  end
%   isubi = (isub - 1) * 2 + 1;
%   if modi == 6 
%     subko = subki(isubi); % not used
%   end
  
  % initialise parameters of cnvg
  itct = 0;
  x333 = []; y333 = [];
  x222 = []; y222 = [];
  ymax = [];
  xmax = [];
  % 118 format(f8.2,f5.1)
  % start thickness convergence loop
  
  gt128_set = 0;
  gt130_set = 0;
  
  iter = 1;
  while iter % 1118 continue = 0;
    gt1118_set = 0;
    
    if ~gt130_set
      if ~gt128_set
        % delay outputs until convergence is complete
        if (modi <= 4) % else goto 128
          % write(iout,119)mode,subko,d
          d = d / xinch;   % [inch]
          
          % 25/10/85
          % no. 1
          % 
          % part ~.- pavement~                                      ~-2f.3
          
          % 119 format(' '/' mode k subbase subgrade pavement thickness'/'
          %1 ',i3,f17.2,f21.1/)
          
          % goto 128
          
          % %        120 write(iout,121)mode
          % %        121 format(' '/' mode'/' ',i3/)
          % if (mode - 3) <= 0 % then goto 122 else goto 124
          %   spcfl = 0; % line 122
          %   amax = 0;  % line 123
          %   % goto 129
          % end
          % % line 124 %read(5,125)spcfl,amin,amax
          % spcfl = spcfl / xinch;
          % %        125 format(f6.2,2(f6.1))
          % alphd = amin;
          % alph = amin / 180 * pi;
          % %        write(iout,126)amin,amax
          % %        126 format(' rotate from',f6.1,' to',f6.l,' degrees'/)
          % % goto 130
          % d = 10;
        end
      end
      
      gt128_set = 0;
      % line 128
      if d <= 0
        d = 0; % d = thickness  ' gfh 07/06/08.
      end
      % 128      xxl = sqr(d ^ 3 / subk) ' error if d is negative.
      xxl = sqrt(d ^ 3 / subk);
      if (xxl < 0)
       xxl = 0;
      end
      spcfl = 24.1652 * sqrt(xxl); % radius of relative stiffness.
      % 24.1652 = (4,000,000 / (12 * (1.0 - 0.15 * 0.15))) ^ 0.25
      % goto 123
      amax = 0; % line 123
      
      alph = 0; % line 129
      alphd = 0;
    end
    
    if (mode - 3) > 0 % then goto 130 else goto 134
      gt130_set = 0;  % reset parameter
      % 130      %write(iout,131)alphd
      % 131 format(' rotation angle',f7.1/)
    end
    % line 134
    for l = 20:10:100 %134  do 320 l=20,100,10
      % initialise parameters
      
      xl = l;
      if (spcfl ~= 0), xl = spcfl; end
      if (modi <= 4) % else goto 138
        if (mode - 2) >= 0 % then goto 136 else goto 138
          xlo = xl * xinch; % line 136
          % write(iout,137)xlo
          % 137 format(' rad. rel. stiff.', f7.2,/)
        end
      end
%       ax = 0.5 * (sqrt(area / 0.5227)) / xl; % line 138
%       bx = area / (pi * ax * xl * xl);
      % added by comfaa
      axoverbx = pi / (4 * 0.5227); % gfh 08/25/08. set ellipse aspectratio
      % axoverbx = 1# '/ axoverbx
      ax = sqrt(area * axoverbx / pi) / xl;
      ax2 = ax * ax;
      bx = ax / axoverbx; % end set aspect ratio.
      bx2 = bx * bx;
      % end added by comfaa
      fwhl = 0;
      ftot = 0;
      facc = 0;
      k = 1;
      nwheelsforcut(isub) = m;
%       iwheels = m; % gfh ** 02/06/06.
      
      % initialise
      e = zeros(1,9);
      
      k_loop = 1;
      while k_loop % 139
        
        % k
        % initialise parameters
        gt310_set = 0;
        
        for n = 1:m % 139 do 196 n=1,m
          % go to (140,140,140,148),mode
          % if mode == 1 | mode == 2 | mode == 3 % then goto 140
          if mode ~= 4 % else goto 148
            % line 140
            if (k - 2) < 0
              % goto 141
              if (y(n) * x(n)) == 0 % 141 then goto 142 else goto 145
                if y(n) == 0 % 142 then goto 143 else goto 144
                  beta(n) = 0; %143
                  % goto 146
                else
                  beta(n) = 0.5 * pi; % 144
                end
                % goto 146
              else
                beta(n) = atan(y(n) / x(n)); % 145
              end
              alph = -beta(n); % 146
              % goto 148
            elseif (k - 2) == 0
              % goto 147
              alph = pi / 2 - beta(n); % 147
%             elseif (k - 2) > 0 % goto 148
            end
          end

          % 25/10/85
          % no. 1
          % 
          % 3-264 aerodrome design manual

          xhn = abs(x(n) / xl);  % 148
          xhn2 = xhn * xhn;
          xkn = abs(y(n) / xl);
          c = (ax * xkn) ^ 2 + (bx * xhn) ^ 2 - (ax * bx) ^ 2;
          if c > 0 % goto 149 else goto 160
            thetl_set = 0;
            if (ax - abs(xhn)) == 0 % 149 goto 159 else goto 150
              slp1 = (xkn ^ 2 - bx ^ 2) / (2 * xhn * xkn); % 159
              thet2 = pi / 2;
              thetl_set = 1; % goto 154
            else
              slp1 = (-(xhn * xkn) - sqrt(c)) / (ax2 - xhn2); % 150
              slp2 = (-(xhn * xkn) + sqrt(c)) / (ax2 - xhn2);
              if (slp2 - slp1) < 0 % goto 151 else goto 152
                stor3 = slp2; % 151
                slp2 = slp1;
                slp1 = stor3;
              end
              thet2 = atan(slp2); % 152
              if xhn ~= 0 % goto 153 else goto 155
                gt155_set = 0;
                if (slp2 - xkn / xhn) >= 0 % 153 else goto 155
                  thetl_set = 1; % goto 154
                else
                  gt155_set = 1;
                end
              else
                gt155_set = 1;
              end
              if gt155_set
                thet1 = pi - atan(abs(slp1)); % 155
                % goto 158
              end
            end

            if thetl_set
              % line 154
              if slp1 < 0 % 154 goto 157 else goto 156
                thet1 = -atan(abs(slp1)); % 157
              else
                thet1 = atan(slp1); % 156
                % goto 158
              end
            end
            dthet = (thet2 - thet1) / 20; % 158
            thet = thet1 + dthet / 2;
            % goto 161
            j = 20; % 161
            s = 1;

          else
            thet1 = (-2 * pi) / 88; % 160
            dthet = -thet1;
            j = 44;
            s = -1;
            thet = thet1 + dthet;
            % goto 162
          end
          
          xu(n) = 1; % 184
          if (y(n) * x(n)) < 0 % then goto 183 else goto 184
            xu(n) = -1; % 183
            % goto 185;
          end
          y6 = sin(abs(dthet));
          
          set_dfwhl = 1;
          cqdrt = (bx * xhn) ^ 2 + (ax * xkn) ^ 2 - (ax * bx) ^ 2;
          rslt = ax2 - xhn2; % 165
          if (rslt < 0), rslt = 0; end
          
          
          for i = 1:j % 162 do 186 i=1,j
            
            % doevents
            % if stopcomputation then
            %   stopcomputation = false
            %   goto 370
            % end
            if (thet - .5 * pi) ~= 0 % goto 163 else goto 165
              if (thet - 1.5 * pi) ~= 0 % 163 goto 164 else goto 165
                aqdrt = bx2 + (ax * tan(thet)) ^ 2; % 164
                bqdrt = -2 * (xhn * bx2 + xkn * tan(thet) * ax2);
                
                discr = bqdrt ^ 2 - 4 * aqdrt * cqdrt;
                discr = max(discr,0); %if (discr < 0), discr = 0; end
                p1 = (-bqdrt - sqrt(discr)) / (2 * aqdrt) / cos(thet);
                p2 = (-bqdrt + sqrt(discr)) / (2 * aqdrt) / cos(thet);
                % goto 166
              end
            else
              p1 = xkn - (bx / ax) * sqrt(rslt);
              p2 = xkn + (bx / ax) * sqrt(rslt);
            end
            if (p2 - p1) < 0 % 166 then goto 167 else goto 168
              stor1 = p2; % 167
              p2 = p1;
              p1 = stor1;
            end

            % 25 /10/85
            % no. 1
            % 
            % part 3.- pavements                         3-265

            % if (p2 - 3#) < 0 % 168 then goto 171 else goto 169
            % if (p1 - 3#) <= 0 %169 then goto 170 else goto 180
            fwhl_set = 1;
            % p2 = 3# %170
            if (p2 - rigidcutoff) >= 0 % 168 then goto 169 else goto 171
              if (p1 - rigidcutoff) <= 0 % 169 then goto 170 else goto 180
                p2 = rigidcutoff; % 170
                % the cutoff radius passes through the tire contact patch.
                nwheelsforcut(isub) = n * 2;
              else
                fwhl_set = 0; % goto 180
              end
            end
            if fwhl_set
%               felm = 0; % 171
              if (i - .5 * j) == 0; % then goto 172 else goto 175
                % if (p2 - 3#) < 0 % 172 then goto 174 else goto 173
                icode = 0; % 174
                if (p2 - rigidcutoff) >= 0 % 172 goto 173 else goto 174
                  icode = 1; % 173
                  % goto 175
                end
              end
              % continue = 0; % 175
              
              if p1 ~= 0 % then goto 177 else goto 176
                if p2 ~= 0 % 177 then goto 179 else goto 178
                  v2 = 2 / pi * log( abs(p2 * .5) ); % 179
                  v1 = 2 / pi * log( abs(p1 * .5) );
                  % goto 181
                else
                  v2 = 0; % 178
                  % goto 181
                end
              else
                v1 = 0; % 176
                % goto 181
              end
              % computation of the hankel functions.
              b(2) = (p2 / 3) ^ 2; % 181
              a(2) = (p1 / 3) ^ 2;
              for ka = 4:2:14
                b(ka) = b(ka - 2) * b(2);
                a(ka) = a(ka - 2) * a(2); % 182
              end
              
%               d2 = (b(2) - s * a(2)) * -2.22121e-1;
%               d4 = (b(4) - s * a(4)) * 2.53125;
%               d6 = (b(6) - s * a(6)) * -1.31648;
%               d8 = (b(8) - s * a(8)) * -1.77944e-1;
%               d10 = (b(10) - s * a(10)) * 4.01e-2;
%               d12 = (b(12) - s * a(12)) * 1.429e-1;
%               dv2 = (v2 * b(2) - s * v1 * a(2)) * -4.5;
%               dv6 = (v2 * b(6) - s * v1 * a(6)) * 1.89846;
%               dv10 = -3.99e-2 * (v2 * b(10) - s * v1 * a(10));
%               dv14 = (v2 * b(14) - s * v1 * a(14)) * 9.9e-5;
%               d20 = (b(2) - s * a(2)) * -6.056e-1;
%               d40 = (b(4) - s * a(4)) * -6.3281e-1;
%               d60 = (b(6) - s * a(6)) * 2.53e-1;
%               d80 = (b(8) - s * a(8)) * 2.2224e-2;
%               d100 = (b(10) - s * a(10)) * -4.28e-3;
%               d120 = (b(12) - s * a(12)) * -1.05e-4;
%               dv20 = (v2 * b(2) - s * v1 * a(2)) * 2.25;
%               dv60 = (v2 * b(6) - s * v1 * a(6)) * -3.1639e-1;
%               dv100 = (v2 * b(10) - s * v1 * a(10)) * 3.944e-3;
%               diff0 = d120 + dv100 + d100 + d80 + dv60 + d60 + d40 + d20 ...
%                 + dv20 + 0.5 - 0.5 * s;
%               diff1 = dv14 + d12 + dv10 + d10 + d8 + dv6 + d6 + d4 + d2 + dv2;

              diff0 = (b(12)-s*a(12))*-1.05e-4 + (v2*b(10)-s*v1*a(10))*3.944e-3 + ...
                (b(10)-s*a(10))*-4.28e-3 + (b(8)-s*a(8))*2.2224e-2 + ...
                (v2*b(6)-s*v1*a(6))*-3.1639e-1 + (b(6)-s*a(6))*2.53e-1 + ...
                (b(4)-s*a(4))*-6.3281e-1 + (b(2)-s*a(2))*-6.056e-1 ...
                + (v2*b(2)-s*v1*a(2))*2.25 + 0.5 - 0.5*s;
              diff1 = (v2*b(14)-s*v1*a(14))*9.9e-5 + (b(12)-s*a(12))*1.429e-1 + ...
                -3.99e-2*(v2*b(10)-s*v1*a(10)) + (b(10)-s*a(10))*4.01e-2 + ...
                (b(8)-s*a(8))*-1.77944e-1 + (v2*b(6)-s*v1*a(6))*1.89846 + ...
                (b(6)-s*a(6))*-1.31648 + (b(4)-s*a(4))*2.53125 + ...
                (b(2)-s*a(2))*-2.22121e-1 + (v2*b(2)-s*v1*a(2))*-4.5;
              
              % 185
              y1 = y6 * cos( 2 * (thet + alph * xu(n)) );

              % 25/10/85
              % no 1
              % 
              % 3-266 aerodrome design manual

              % moment due to current slice from current wheel.
              felm = xl ^ 2 / 8 * (1.15 * abs(dthet) * diff1 + 1.7 * y1 * ...
                (diff1 / 2 + diff0 - 0.5 + 0.5 * s));
              thet = thet + dthet;
              fwhl = fwhl + felm; % 186 accumulated moment.              
              
            else
              fwhl = 0; % 180
              % the tire footprint is completely outside the cutoff radius.
              icode = 2;
              % iwheels = iwheels - 1 ' this does not count wheels. 
              % don't know why.
              nwheelsforstress(isub) = n * 2;
              set_dfwhl = 0;
              break % break i for loop and goto 187
            end

          end % end i for loop
          
          if set_dfwhl
            dfwhl(n) = fwhl; % total moment due to current wheel.
          end
          % debug.print n; fwhl
          % 187 go to (188,188,188,192),mode
          % if mode == 1 | mode == 2 | mode == 3 % 187 then goto 188
          if mode ~= 4 % else goto 192
            if (k - 2) <= 0 % 188 then goto 189 else goto 190
              f(n, k) = fwhl; % 189
              % goto 192
            else
              if (k - 5) <= 0 % 190 then goto 191 else goto 192
                f(n, k - 2) = fwhl; % 191
              end
            end
          end

          count = fwhl * 1e4 / xl ^ 2; % 192
          dcount(n) = count;
          idcode(n) = icode;
          facc = fwhl + facc;
%           if modi <= 4 % else goto 196
%             % go to (196,193,193,194),mode
%             if modi <= 4 && mode ~= 1 % else goto 196
%               if mode == 2 || mode == 3
%                 % goto 193
%                 if (k - 8) > 0 % 193 then goto 194 else goto 196
%                   % 194 write(iout,195)n,fwhl,icode,count
%                   % 195 format(' ',10x,'whl. no.',i3,5x,'f',f9.4,3x,'code',
%                   % i2,5x,'count',1f7.1)
%                 end
%               elseif mode == 4
%                 % goto 194
%                 % 194 write(iout,195)n,fwhl,icode,count
%                 % 195 format(' ',10x,'whl. no.',i3,5x,'f',f9.4,3x,'code',
%                 % i2,5x,'count',1f7.1)
%               end
% 
%             end
%           end
          fwhl = 0; % 196
          % debug.print n; p1 * xl; p2 * xl ' gfh ** 02/06/06.
        end % next n
        % nwheelsforstress(isub) = iwheels
        % gfh ** 02/06/06.
        % debug.print "iwheels = "; iwheels; p1 * xl; p2 * xl
        ftot = ftot + facc;
        e(k) = ftot;
%         totct = ftot * 10000 / (xl) ^ 2;
        if (modi <= 4) % else goto 200
          % go to (200,197,197,198),mode
          if mode ~= 1 % else goto 200
            km8_set = 0;
            if mode == 2 || mode == 3
              km8_set = 0; % goto 197
            elseif mode == 4
              km8_set = 1; % goto 198
            end
            if (k - 8) > 0 || km8_set % 197 then goto 198 else goto 200
              % 198 write(iout,199)ftot,totct
              % 199 format(' ',20x,'total f',f9.4,8x,'total count',f7.1/)
            end
          end
        end

        % 200 go to (201,201,201,310),mode
%         if mode == 1 || mode == 2 || mode == 3 % 200 % goto 201
        if mode == 4
          gt310_set = 1;
          break % break k_loop while loop and goto 310
          %%%%%%%%%%%%%%%%%%%%%%%%
        end
        % 201 go to (215,202,213,213,213,214,214,214,216),k
        if k == 2
          % goto 202
          xnmr = 0; % 202
          denom = 0;
          % do 207 n=1,m
          for n = 1:m
            ass = sin(2 * beta(n));
            ac = cos(2 * beta(n));
            if (abs(ass) - 1e-4) < 0 % then goto 203 else goto 204
              ass = 0; % 203
            end
            if (abs(ac) - 1e-4) < 0 % 204 then goto 205 else goto 206
              ac = 0; % 205
            end
            xnmr = xnmr - abs(f(n, 1) - f(n, 2)) * ass; % 206
            denom = denom + abs(f(n, 1) - f(n, 2)) * ac;
            % continue = 0; % 207
          end % next n
          if xnmr == 0 % then goto 208 else goto 209
            % 208       alph = pi / 4# * (1# + dsign(1#, denom))
            alph = pi / 4 * (1 + sign(denom)); % 208
            % goto 212
          else
            if denom == 0 % 209 then goto 210 else goto 211
              alph = 0.5 * pi * (1 + .5 * sign(xnmr)); % 210
              % goto 212
            else
              % 211
              alph = .25 * pi * (1 + sign(denom)) + .5 * atan(xnmr / denom);
            end
          end
          alphd = 180 * alph / pi; % 212
          % goto 215
        elseif k == 3 || k == 4 || k == 5
         %  goto 213
          [ymax, y] = rigidXYmax(m, xl, e(4), e(3), e(5), k, y, ymax); % 213
          % goto 215
        elseif k == 6 || k == 7 || k == 8
          % goto 214
          [xmax, x] = rigidXYmax(m, xl, e(7), e(6), e(8), k, x, xmax); % 214
        elseif k == 1 % 201
          % goto 215
        elseif k == 9
          break % break k_loop while loop and goto 216
        end

        % 25/10/85
        % no. 1

        % p ~ r t   '1 -- p:l ~r~ m~ n t c        ~    7

        k = k + 1; % 215
        ftot = 0;
        facc = 0;
      end % end k_loop while loop goto 139
      
      
      while ~gt310_set % else goto 310
        
        y = y - ymax; % 216
        x = x - xmax;
        % for n = 1 : m % 216
        %   y(n) = y(n) - ymax;
        %   x(n) = x(n) - xmax; % 217
        % end % next n
        
        if (modi <= 4 && alphd < 0) % else goto 240;
          if (mode - 2) < 0 % then goto 218 else goto 232
            strs = 6 * q * ftot / d ^ 2; % 218
            st(inn) = strs;
            dx(inn) = d;
            
            if (d - 10) <= 0 % then goto 219 else goto 222
              if (strs - 620) <= 0 % 219 then goto 220 else goto 221
                inn = inn - 1; % 220
                d = d / 1.3;
                gt128_set = 1; % goto 128
                break % break gt310_set while loop
              end
              il = inn; % 221
              inn = 8;
              d = 13;
              gt128_set = 1; % goto 128
              break % break gt310_set while loop
            end
            if (strs - 620) > 0 % 222 then goto 223 else goto 224
              il = inn; % 223
            end
            if (strs - 280) > 0 % 224 then goto 225 else goto 226
              inn = inn + 1; % 225
              d = 1.3 * d;
              gt128_set = 1; % goto 128
              break % break goto310_set while loop
            end
            ih = inn; % 226
            inn = il + 1;
            id = dx(inn - 1);
            d = id;
            d = d + 1;
            % write(iout,227)
            % 227 format(' '//' ',24x,'thickness',3x,'max. stress')
            
            gt228_set = 1;
            while gt228_set
              ra = log(st(inn - 1) / st(inn)) / 0.262363; % 228
              rb = log(st(inn - 1)) + ra * log(dx(inn - 1));
              strs = exp(rb - ra * log(d));
%               doo = d * xinch;      % [cm]
%               strso = strs / xpres; % [MPa]
              % write(iout,229)doo,strso
              % 229 format(' ',25x,f5.1,f13.1)
              if (strs - 280) <= 0 % else goto 230
                gt310_set = 1; % goto 310
                break % break the gt228_set while loop
              end
              d = d + 0.5; % 230
              if (d - dx(inn)) > 0 % then goto 231 else goto 228
              
                inn = inn + 1; % 231
                if (inn - ih) > 0 % else goto 228
                  gt310_set = 1; % goto 310
                  break % break the gt228_set while loop
                end
                
              end
            end
            if gt310_set
              break % break the gt310_set while loop and goto 310
            end
            
            if (inn - ih) > 0
              break % break the gt310_set while loop and goto 310
            end
          end

          l234_set = 1;
          if (alphd) < 0 % 232 then goto 233 else goto 234
            alphd = 180 + alphd; % 233
            if (modi > 4)
              l234_set = 0; % goto 240
            end
          end
          if l234_set
            % 234 write(iout,235)xmax,ymax,alphd
            % 235 format('',10x,'xmax',f5.1,5x,'ymax',f5.1,3x,'max. angle',
            % f7.1/)
          end
        end
        
        % continue = 0; % 240
        
        if (mode - 3) >= 0
          break % break the gt310_set while loop and goto 310
        else % else goto 250
          strs = 6 * q * ftot / (d ^ 2 + 1e-20); % 250 gfh 07/06/08.
          
          % converge on required thickness.
          xintrm = area * q;
          
          % 25/10/85
          % no. 1
          % 
          % 3-268 aerodrome design manual
          
          if (modi == 5), fctn = xintrm * 400 / strs; end
          % if strs = 0 then ' gfh *** 02/06/06
          %  fctn = 0
          % else
          
          % start gfh 06/12/08.
          if (modi == 6)
            if acn_mode_true % execute the icao program statement.
              fctn = xintrm * 398.85 / strs;
              % 398.85378 psi = 2.75 mpa = flexural strength of 620.96 psi 
              % times the stress ratio from the pca fatigue equation at 
              % 10,000 coverages
            else % pca fatigue equation
              % pca fatigue equation from faa curve fit
              % stressratio = 0.970381 - 0.035661 * log(coverages)
              % pca fatigue equation from boeing
              stressratio = 0.9725 - 0.03585 * log(coverages);
              fctn = xintrm * concreteflexuralstrength * stressratio ...
                / strs;
            end
          end
          % end gfh 06/12/08.

          if (modi > 4)
            % call cnvg
            % rigidCnvg(iter, fctn, xintrm, d, modi, itct);
%             [iter, itct, d, x222, y222, x333, y333] = rigidCnvg(iter, fctn, xintrm, d, modi, itct, x222, y222, x333, y333);
            
            % subroutine cnvg converges on reference thickness

            iter = 1;
            stopiter = 1;

            gt20_set = 0;
            if itct == 0 % goto 30
              itct = 1; % 30
              y222 = 0;
              x222 = 0;
              y333 = d;
              x333 = fctn;
              gt20_set = 1; % goto 20
            end

            if ~gt20_set, itct = itct + 1; end
            loop = 1;
            while loop
              if ~gt20_set
                if (itct > 20) 
                  break % goto 40
                end
                if (abs((fctn - xintrm) / xintrm) < 1e-4) 
                  break % then goto 40
                end
                if (fctn <= xintrm) % else goto 10
                  y222 = d;
                  x222 = fctn;
                  % goto 20
                else
                  y333 = d; % 10
                  x333 = fctn;
                end
              end
              d = y222 + (y333 - y222) * (xintrm - x222) / (x333 - x222); % 20
              % return 1 goto 1118 % exit sub
              stopiter = 0;
              break
            end
            
            if stopiter
              % continue = 0; % 40
              iter = 0;
            end
            iterations(isub) = itct;

            
          end
        end
        
        if iter % if iter then goto 1118 (start of iter while loop)
          gt1118_set = 1;
          break % break for gt310_set while loop
        end
    %-------------

        if (modi > 4) % 260 else goto 270
          % write outputs(delayed until convergence was complete).
%           doo = d * xinch;  % [cm]
          xlo = xl * xinch; % [cm]
%           fprintf('xmax: %d ymax: %d angle %d \n',xmax,ymax,alphd);
          % commented out in Comfaa
          % write(iout,119) modi, subo, doo
          % 119 format(' '/' mode  k subbase subgrade pavement thickness'/'
          % write(iout,137) xlo
          % 137 format(' rad. rel. stiff.', f7.2,/)
          % write(iout,195)(n,dfwhl(n),idcode(n), dcount(n), n=l,m)
          % 195 format(' ',10x,'whl. no.',i3,5x,'f',f9.4,3x,'code',i2,5x,
          % 'count',write(iout,199) ftot, totct
          % 199 format(' ',20x,'total f',f9.4,8x,'total count',f7.1/)
          % write(iout,235) xmax, ymax, alphd
          % 235 format(' ',10x,'xmax',f5.1,5x,'ymax',f5.1,3x,'max. angle',
          % f7.1/)
          % end commented out in Comfaa

          % if printdebug
          %   debug.print
          %   debug.print "mode = " & format(modi, "0") & " k support = " 
          %    & format(subk, "0.00") & " thick = " & format(doo, "0.00")
          %   debug.print "rad.rel.stiffness = " & format(xl, "0")
          %   debug.print " no. whls f (moment?)  idcode(n)  dcount(n)"
          %   for n = 1:m
          %     debug.print "   " & format(n, "0") & " " & format(dfwhl(n), 
          %      "0.0000") & "  " & "stress = " & format(dfwhl(n) * 6# * 
          %      q / (d ^ 2 + 1e-20), "0.000") & "  " & format(idcode(n), 
          %      "0.00") & "  " & format(dcount(n), "0.00")
          %   end % next n
          %   debug.print "total f = " & format(ftot, "0.000") & " total 
          %    stress = " & format(ftot * 6# * q / (d^2 + 1e-20), "0.000") 
          %    & " total count = " & format(totct, "0")
          %   debug.print "xmax = " & format(xmax, "0.000") & " ymax = 
          %     " & format(ymax, "0.000") & " max. angle = " & 
          %     format(alphd, "0.000")
          %   debug.print
          % end
        end
        % continue = 0; % 270
        strso = strs / xpres; % [MPa] % xpres = 145.0377 = psi/mpa.
        % if printdebug
        %   debug.print
        %   debug.print "mode = " & format(modi, "0") & " k support = " 
        %    & format(subk, "0.00") & " thick = " & format(d, "0.00")
        %   debug.print "rad.rel.stiffness = " & format(xl, "0")
        %   debug.print "whl no. x(n) y(n) f (moment?) idcode(n) dcount(n)"
        %   for n = 1:m
        %     sout = "    " & format(n, "0") & "  " & format(x(n), "0.00") 
        %      & "  " & format(y(n), "0.00")
        %     sout = sout & "   " & format(n, "0") & " " & format(dfwhl(n), 
        %       "0.0000") & "  " & "stress = " & format(dfwhl(n) * 6# * q / 
        %       (d ^ 2 + 1e-20), "0.000") & " " & format(idcode(n), "0.00") 
        %       & "  " & format(dcount(n), "0.00")
        %     debug.print sout
        %   end % next n
        %   debug.print "total f = " & format(ftot, "0.000") & " total
        %     stress = " & format(ftot * 6# * q / (d^2 + 1e-20), "0.000") & 
        %     " total count = " & format(totct, "0")
        %   debug.print "xmax = " & format(xmax, "0.000") & " ymax = 
        %     " & format(ymax, "0.000") & " max. angle = "
        %     & format(alphd, "0.000")
        %   debug.print
        % end

        % ikawa seattle
        % if index3stresscalc
        %   frmgear.txtstress.text = format(ftot * 6 * q / (d ^ 2 + 1e-20), 
        %     "0.00")
        % end

        % write(iout,280)strso
        % 280 format(' ',10x,'max. stress',f7.1)
        % save number of iterations required for convergence.
        % if(modi .gt. 4) write(iout,290) itct
        % 290 format('+', 36x, 'iterations', i5)

        % compute and write acn, and return to start of isub while loop.
        if (modi == 6)
          % call cacn 
          [acn] = rigidCacn(d, isub);
        end
        dout(isub) = d;
        xlout(isub) = xlo;
        strsout(isub) = strso;
        if acn_mode_true
          % if coverages = standardcoverages and inputkvalue = 0 then
          acnout(isub) = acn;
        else
          acnout(isub) = 0;
        end
        acnrigid(isub) = acnout(isub);
        acnrigidk(isub) = acnk(isub);
        rigidthickness(isub) = d;
        rigidstress(isub) = strsout(isub);
        % sss$ = frmacn.txtoutput.text
        % sss$ = sss$ & lpad(6, format(acnk(isub), "#,##0.00"))
        % sss$ = sss$ & lpad(6, format(d, "#,##0.00"))
        % sss$ = sss$ & lpad(6, format(acnout(isub), "#,##0.00"))
        % sss$ = sss$ & lpad(6, format(strsout(isub), "#,##0.00")) & vbcrlf
        % frmacn.txtoutput.text = sss$
        % call writeoutputgrid
        % doevents

        % if(modi .eq. 6) write(iout,300) acn
        % 300 format('+', 57x, 'acn , f6.1, //)
        
        gt310_set = 1;
      end % 310 end of gt310_set
      
      if gt1118_set
        break % break l for loop and goto 1118 begin of iter while loop
      end
      
      if gt128_set
        break % break l for loop and goto 128
      end
      
%       xmaxtemp = xmax; % 310 gfh 09/28/08. to plot the correct values.
%       ymaxtemp = ymax;
      % 310       xmax = 0#
      xmax = 0;
      ymax = 0;
      
      if (modi == 6)
        gt1117_set = 1; % goto 1117
        break % break the l for loop
      end
      if (spcfl) == 0 % goto 320 else goto 330
        % continue = 0; % 320
      else
        break % break l for loop and goto 330
      end
    
    end % 320 end for loop next l
    
    if gt1117_set
      break % break the iter while loop and goto 1117
    end
    %---
  % % % end
    if ~gt128_set
      if (mode - 3) > 0 % 330 then goto 340 else goto 350
        alphd = alphd + 5; % 340
        alph = alphd / 180 * pi;
        if (alphd - amax) <= 0
          gt130_set = 1; % goto 130 else goto 350
        end
      end
    end
    if ~gt130_set
      % 350 jbs = jbs + 1
      % write(iout,360)
      % 360 format(' '////)
      % if (jobs - jbs) <= 0 then goto 370 else goto 102
      % % % continue = 0; % 370
    end
  end % 370
end % 370

% xmax = xmaxtemp;
% ymax = ymaxtemp;
% call writerigidoutputdata
      
% exit sub
% acnout % result

% toc