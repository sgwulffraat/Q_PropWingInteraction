function sharpness = getAirfoilSharpness(obj,Shared)
% Calculates sharpness of an airfoil, using the shared format
% of the airfoil's object.
% Sharpness is defined as the vertical distance between the points
% on the upper surface which lie at 0.15% and 6% of chord, as a
% percentage of chord, as is in accordance to the DATCOM definition.

y1 = interp1(Shared(:,1),Shared(:,2),0.0015);
y2 = interp1(Shared(:,1),Shared(:,2),0.06);
sharpness = (y2-y1)*100; 

end