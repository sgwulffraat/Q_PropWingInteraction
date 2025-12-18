function state = torn_State(Alt,M,CC,alpha,beta,P,Q,R)

% Prepares free-stream flow conditions for Tornado.


% ISA
ATM = Atmosphere(Alt);
ATM0 = Atmosphere(0);
T_h          	= ATM.Temperature;                                          % Ambient temperature at the specific altitude      [K]        
T_0             = ATM0.Temperature;
q             	= T_h / T_0;                                                % Temperature ratio                                 [-]        
P_h            	= 1011325 * q^( 5.2561 );                                   % Ambient air pressure at the specific altitude     [N/m^2]    
d            	= ATM.Pressure;                                             % Relative pressure ratio                           [-]        
rho            	= ATM.Density;                                              % Ambient air density at the specific altitude      [kg/m^3]   
a               = ATM.SpeedOfSound;                                         % Speed of sound                                    [m/s]      
V             	= M * a;                                                    % Airspeed as requested by Tornado                  [m/s]
mu_0         	= ATM.DynamicViscosity;                                                 % Dynamic viscosity at 0m               [kg/m/s]                                            [kg/m/s]
mu           	= mu_0 * ( T_0 + 110 ) / ( T_h + 110 ) * ( T_h / T_0 )^1.5;             % Dynamic viscosity                     [kg/m/s] 
v            	= mu / rho;                                                             % Kinematic viscosity                   [m^2/s]


% Setting free-stream conditions
state.AS        = V;
state.alpha     = alpha * pi/180;
state.betha     = beta * pi/180;
state.P         = P * pi/180;
state.Q         = Q * pi/180;
state.R         = R * pi/180;
state.rho       = rho;
state.ALT       = Alt;
state.Mach      = M;
state.pgcorr    = CC;                                                       % Compressibility correction option


% Added
state.PG        = 1 / ( sqrt( 1 - M^2 ));
state.q         = 0.5 * state.rho * state.AS ^ 2;
state.v         = v;

end