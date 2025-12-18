   function y = AirfoilArea(obj,xinitial,xfinal)
     y = (0.197933*xfinal^(3/2)-0.063*xfinal^2-0.117*xfinal^3+0.071075*xfinal^4-0.0203*xfinal^5)-(0.197933*xinitial^(3/2)-0.063*xinitial^2-0.117*xinitial^3+0.071075*xinitial^4-0.0203*xinitial^5);
     end