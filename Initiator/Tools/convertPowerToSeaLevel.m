function [ Power_SeaLevel ] = convertPowerToSeaLevel(Power,Altitude)
% Conversion from a given Power to the equivalent power at sea level. 
% Based on Ruijrok eq(6.7-11) 
% 
% Written by: Arne Slingerland (2014)

ATM = Atmosphere(Altitude);
SeaATM = Atmosphere(0);
rho = ATM.Density;
rho_0 = SeaATM.Density;

if Altitude<11000
    Power_SeaLevel = Power / (rho/rho_0)^0.75;
else
    ATM11km = Atmosphere(11000);
    rho_11km = ATM11km.Density;
    Power_11km = Power / (rho/rho_11km);
    Power_SeaLevel = Power_11km / (rho_11km / rho_0)^0.75;
end

end