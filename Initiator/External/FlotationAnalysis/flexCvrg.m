function [iter, itct, y111, y222, x222, y333, x333] = flexCvrg(fctn, trgt, y111, y222, x222, y333, x333, itct)
% private static sub cvrg(iter as boolean, fctn as double, trgt as double, y111 as double, mode, itct as integer)
%  dim iter as integer, itct as integer
%  subroutine cvrg converges on reference thickness
  
%   dim x222 as double, x333 as double, y222 as double, y333 as double
% itct
% fprintf('y222 %d y111 %d\n',y222,y111);
if (itct == 0) % then goto cvrg30
  % cvrg30:
  itct = 1;
  y222 = 0;
%   x222 = 0;
  x222 = 300;
  y333 = y111;
  x333 = fctn;
  % goto cvrg20
else
  itct = itct + 1;
  if (itct > 100) || (abs((fctn - trgt) / trgt) < 0.001) ...
      || (abs((y222 - y111) / y111) < 0.001)
    % then goto cvrg40
    % decrease 0.001 for closer match to target cbr. gfh 02/11/04. left 
    % at 0.001 to be compatible with other implementations of the program.
    % if (abs((fctn - trgt) / trgt) < 0.001) then goto cvrg40
    % if (abs((y222 - y111) / y111) < 0.001) then goto cvrg40
    % cvrg40:
    itct = 0;
    %  debug.print "iter = false"
    iter = false;
    
    return
  end
  
  if (fctn < trgt) % then goto cvrg10
    % cvrg10:
    y333 = y111;
    x333 = fctn;
  else
    y222 = y111;
    x222 = fctn;
    % goto cvrg20
  end
end
% cvrg20:
% y111 = y222 + (y333 - y222) * (trgt - x222) / (x333 - x222);
y111 = y222 + (y333 - y222) * (log10(trgt) - log10(x222)) / ...
  (log10(x333) - log10(x222));
% fprint('y111: %c \n',y111);
iter = true;
% debug.print "iter = true"
return
%   exit sub   % not converged.