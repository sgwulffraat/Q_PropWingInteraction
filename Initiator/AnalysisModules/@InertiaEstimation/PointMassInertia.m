%%% Inertia Estimation of Point Masses %%%
%%% systems, operational items and landing gear are assumed to be point masses %%%

function I = PointMassInertia(obj,Weight,CG,AircraftCG)

Inertia = zeros(3,3) ;
Inertia(1,1) = Weight  * ((CG(2)-AircraftCG(2))^2 + (CG(3)-AircraftCG(3))^2) ;
Inertia(2,2) = Weight  * ((CG(1)-AircraftCG(1))^2 + (CG(3)-AircraftCG(3))^2) ;
Inertia(3,3) = Weight  * ((CG(1)-AircraftCG(1))^2 + (CG(2)-AircraftCG(2))^2) ;
Inertia(1,3) = Weight  * (CG(1)-AircraftCG(1)) * (CG(3)-AircraftCG(3)) ;
Inertia(1,2) = Weight * (CG(1)-AircraftCG(1)) * (CG(2)-AircraftCG(2)) ;
Inertia(2,3) = Weight * (CG(2)-AircraftCG(2)) * (CG(3)-AircraftCG(3)) ;
Inertia(3,1) = Inertia(1,3) ;
Inertia(3,2) = Inertia(2,3) ;
Inertia(2,1) = Inertia(1,2) ;

I = Inertia ;

end