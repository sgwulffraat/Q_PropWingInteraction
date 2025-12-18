function create_polars(Re_min, Re_max, Re_step, M_min, M_max, M_step, a_min, a_max, a_step)
    alpha_lst = a_min:a_step:a_max;
    Re_lst = Re_min:Re_step:Re_max;
    M_lst = M_min:M_step:M_max;
    
    airfoil ='ATR72Smoothed';
    for Re = Re_lst
        for M = M_lst
            create_polar(airfoil,Re, M, [alpha_lst],'xfoil');
        end
    end
    

end 
