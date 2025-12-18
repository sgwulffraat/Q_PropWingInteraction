function [iter, itct, y111, x222, y222, x333, y333] = rigidCnvg(iter, fctn, trgt, y111, modi, itct, x222, y222, x333, y333)
% subroutine cnvg converges on reference thickness

% private static sub cnvg(iter as boolean, fctn as double, trgt as double, 
%   y111 as double, modi as integer, itct as integer)

% dim iter as integer, itct as integer  
% dim y222 as double, y333 as double, x222 as double, x333 as double

iter = true;

gt20_set = 0;
if itct == 0 % goto 30
  itct = 1; % 30
  y222 = 0;
  x222 = 0;
  y333 = y111;
  x333 = fctn;
  % goto 20
  gt20_set = 1;
end

if ~gt20_set, itct = itct + 1; end
loop = 1;
while loop
  if ~gt20_set
    if (itct > 20) 
      break % goto 40
    end
    if (abs((fctn - trgt) / trgt) < 1e-4) 
      break % then goto 40
    end
    if (fctn <= trgt) % else goto 10
      y222 = y111;
      x222 = fctn;
      % goto 20
    else
      y333 = y111; % 10
      x333 = fctn;
    end
  end
  y111 = y222 + (y333 - y222) * (trgt - x222) / (x333 - x222); % 20
  % return 1 goto 1118
  % exit sub
  return % 1
end


% continue = 0; % 40
iter = false;
return % 2 goto 260
         
% 25/10/85
% 
% 3-270 aerodrome design manual
% debug.print "iter = false"