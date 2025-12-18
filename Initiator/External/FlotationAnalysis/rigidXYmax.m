function [ymax, y] = rigidXYmax(m, xl, b, a, c, k, y, ymax)
% private sub xymax(m as integer, xl as double, b as double, a as double, 
%   c as double, k as integer, y() as double, ymax as double)

% dimension y(20)
% dim ab as double, n as integer
% go to (230,215,215,217,220,215,217,220),k

gt217_set = 0;


if k == 1
  
  return % goto 230
  
elseif k == 2 || k == 3 || k == 6
  
  % goto 215
  
elseif k == 4
  
  gt217_set = 1; % goto 217
  
elseif k == 5 || k == 8
  
  % goto 220
  % 220 if(y(1))221,226,226
  if y(1) < 0 % 220 then goto 221 else goto 226

    % 221 if(2.*b-a-c)222,222,223
    if (2 * b - a - c) <= 0 % 221 then goto 222 else goto 223
      a = b; % 222
      b = c;
      k = k - 1;
      % goto 215
    else
      ymax = y(1) + ((a - c) / (2 * b - a - c) + 2 * 1) * 0.025 * xl; % 223
      ab = y(1); % 224
      y = y + ymax - ab;
      % for n = 1:m
      %   y(n) = y(n) + ymax - ab; % 225
      % end
      return % goto 230  
    end
  else
    % 226 if(2.*a-b-c)227,227,229
    if (2 * a - b - c) <= 0 % 226 then goto 227 else goto 229
      y = y + (xl / 20);
      % for n = 1:m % 227
      %   y(n) = y(n) + xl / 20; % 228
      % end

      a = c;
      b = a;
      k = k - 1;
      return % goto 230
    else
      ymax = y(1) + ((c - b) / (2 * a - c - b) + 2 * -1) * 0.025 * xl; % 229
      % goto 224
      ab = y(1); % 224
      y = y + ymax - ab;
      return
    end 
  end
  
elseif k == 7
  
  gt217_set = 1; % goto 217
  
end

if gt217_set
  % 217 if(b-a)218,215,215
  if (b - a) < 0 % then goto 218 else goto 215
    y = y + (xl / 10);
    % for n = 1:m % 218
    %   y(n) = y(n) + xl / 10; % 219
    % end
    return % goto 230
  end
end

% 25/l0/85
% no 1
%
% part 3.- pavements 3-269
y = y - (xl / 20); % 215
% for n = 1:m % 215     
%   y(n) = y(n) - xl / 20; % 216
% end
return % goto 230
    
% continue = 0 % 230

% end sub
% 
% function [g] = parab(a, b, c, d, s, xl)
% % private sub parab(a as double, b as double, c as double, d as double, 
% % s as double, xl as double, g as double)
% 
% g = d + ((a - b) / (2 * c - a - b) + 2 * s) * 0.025 * xl;
% 
% % end sub