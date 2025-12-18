function M_div=TorenbeekMdd(airfoil_type,TcRatio_avg,Sweep05,Cl,wing2D3D)
switch airfoil_type
    case 'Conventional'
        k1=0.87;    % Mason - 1990 - Analytic models for technology integration in aircraft design
        k2=1;
    case 'SC(2)'
        k1=0.935;   % Torenbeek - 2013 - Advanced aircraft design
        k2=1.5;        
end

switch wing2D3D
    case '2D'
        M_div=k1-...
            TcRatio_avg-...
            0.10.*Cl.^k2;
    case '3D'
        M_div=(k1/cosd(Sweep05)-...
            TcRatio_avg./cosd(Sweep05).^2-...
            (0.10.*(1.1.*Cl./(cosd(Sweep05))^2).^k2)./cosd(Sweep05));
end
% k_2D=1; % Original value 1.1 from Torenbeek - Advanced aircraft design (2013)
% cL0=[k1 1 -0.1 0.1];
% c=[0.5 1.02 2+2/3 k2];
% cL0=[k1 1.0149 -0.0686 0.10];
% c=[0.4796 1.07 2 k2];

% Mdd=(cL0(1)./cosd(Sweep05).^c(1)-...
%     cL0(2).*TcRatio_avg./cosd(Sweep05).^c(2)-...
%     cL0(4).*(k_2D.*Cl./(cosd(Sweep05))^c(3)).^c(4))*...
%     (1-1/AR).^cL0(3);

end