function CN_alpha = PropNormForce(obj,ThrustCoeff,PropDiameter,NumberOfBlades,OneQ_Chord,TwoQ_Chord,ThreeQ_Chord,NinetyFive_Chord,Beta)
	%Determination of the Propeller normal force alpha slope - According to Propeller at High Incidence(John De Young)
	f = 1 + 3*ThrustCoeff/8*sqrt(1+2/3*ThrustCoeff);	%Thrust Factor
	Sigma = 4*NumberOfBlades/(3*pi)*ThreeQ_Chord/PropDiameter;	%Solidity Factor
	AvBlade_Chord = 0.16*(0.5*OneQ_Chord + 2*TwoQ_Chord + 2*ThreeQ_Chord + NinetyFive_Chord);	%Average Blade Chord
	Sigma_Eff = AvBlade_Chord/ThreeQ_Chord * Sigma;
	CN_alpha = (4.25*Sigma_Eff/(1+2*Sigma_Eff))*sind(Beta + 8)*f;
end

