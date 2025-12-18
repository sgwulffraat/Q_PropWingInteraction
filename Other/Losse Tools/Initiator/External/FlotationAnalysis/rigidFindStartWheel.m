function [xw, yw] = rigidFindStartWheel(xw, yw, nwheels, iselected)
% private sub findstartwheel(xw() as single, yw() as single, 
% iselected as integer)

res = 10;

n = nwheels;
% redim x(1 to n), y(1 to n), index(1 to n * n)

if isempty(iselected) % iselected not set manually.

  if n > 1
    % find the minimum distance between two wheels.
    minnorm = 1e+20;
    for i = 1:n
      for j = 1:n
        if i ~= j % i <> j
          norm = (xw(i) - xw(j)) ^ 2 + (yw(i) - yw(j)) ^ 2;
          if norm < minnorm, minnorm = norm; end
        end
      end
    end
    minnorml = round(res * minnorm); % round off to integer

    % find the wheel indexes for all wheel pairs with the same
    % separation distance as the minimum, to resolution res.
    ipair = 0;
    for i = 1:n
      for j = 1:n
        if i ~= j % i <> j
          % round to nearest integer
          norml = round(res * ((xw(i) - xw(j)) ^ 2 + (yw(i) - yw(j)) ^ 2));
          % if norml = minnorml then
          if norml < 1.1 * minnorml % gfh 02-02-07 temporary fix for a380
            ipair = ipair + 2;
            index(ipair - 1) = i;
            index(ipair) = j;
          end
        end
      end
    end

  else
    ipair = 1;
    index(ipair) = ipair;
  end

  % call gearcg(xw(), yw(), n, xcg, ycg);
  [xcg,ycg] = gearcg(xw, yw);

  % find the wheel in a minimum separation pair closest to the cg
  minnorm = 1e+20;
  for i = 1:ipair
    norm = (xw(index(i)) - xcg) ^ 2 + (yw(index(i)) - ycg) ^ 2;
    if norm < minnorm
      minnorm = norm;
      iselected = index(i);
    end
  end

end % end iselected not set manually on plot.

minnormx = xw(iselected);
minnormy = yw(iselected);

xw = xw - minnormx;
yw = yw - minnormy;
% for i = 1 to n
%   xw(i) = xw(i) - minnormx
%   yw(i) = yw(i) - minnormy
% next i

% move origin to first index in wheel array.
x = xw;
y = yw;
% for i = 1 to n
%   x(i) = xw(i)
%   y(i) = yw(i)
% next i

% debug.print iselected; (i + iselected - 2) mod n
for i = 1:n
  xw(i) = x(rem((i + iselected - 2), n) + 1); % replaced mod with rem func
  yw(i) = y(rem((i + iselected - 2), n) + 1); % to find remainder
end

%  xcg = xcg - minnormx
%  ycg = ycg - minnormy

%  xgridorigin = xgridorigin - minnormx
%  xgridmax = xgridmax - minnormx
%  ygridorigin = ygridorigin - minnormy
%  ygridmax = ygridmax - minnormy

% end sub

function [xcg, ycg] = gearcg(xw, yw)
% center of gravity assumes all wheels to have same mass and contact area

xcg = sum(sum(xw)) / numel(xw);
ycg = sum(sum(yw)) / numel(yw);