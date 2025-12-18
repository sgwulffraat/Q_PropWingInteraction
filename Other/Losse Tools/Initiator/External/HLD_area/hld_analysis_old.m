function Output = hld_analysis(Input)
% Analysis of different HLD type applied on given wing configuration to see
% if they can meet the required additional lift for takeoffs and landings.
    

    % c_f/c based on front and rear spar positions
    cf_c_TE  = 1 - ( Input.SparPos(2) + 0.05 );
    cf_c_LE  = Input.SparPos(1) - 0.05;
    
    % Reference wing area
    S        = Input.WingPart.planform;
    
    keyboard
    
    % Spanwise position in percentage until there the TE/LE devices go
    TE_stop  = 0.73;
    LE_stop  = 0.96;
    
    
    % Correction factor
    K_lambda = 0.9;
    
    
    %% Calculate the reference wing flapped surface for LE devices
    
    sections_LE(1,2) = (Input.FuselagePart.Width/2*1.3);
    sections_LE(1,4) = interp1( Input.Geom(:,2), Input.Geom(:,4), sections_LE(1,2) );
    sections_LE(1,1) = interp1( Input.Geom(:,2), Input.Geom(:,1), sections_LE(1,2) );
    sections_LE(1,3) = interp1( Input.Geom(:,2), Input.Geom(:,3), sections_LE(1,2) );
    sections_LE(1,5) = interp1( Input.Geom(:,2), Input.Geom(:,5), sections_LE(1,2) );
    
    j = 2;
    
     % Initialize Number of trunks with LE devices
    LE_trunks = 1;
    
    for i = 1:Input.Neng
        if Input.EngineParts(1,i).Position(2) > (Input.FuselagePart.Width/2+0.5)
            if strcmpi(Input.Eng_loc{i},'Wing')
            
                sections_LE(j,2)   = Input.EngineParts(1,i).Position(2) - Input.EngineParts(1,i).Diameter/6;
                sections_LE(j,4)   = interp1( Input.Geom(:,2), Input.Geom(:,4), sections_LE(j,2) );
                sections_LE(j,1)   = interp1( Input.Geom(:,2), Input.Geom(:,1), sections_LE(j,2) );
                sections_LE(j,3)   = interp1( Input.Geom(:,2), Input.Geom(:,3), sections_LE(j,2) );
                sections_LE(j,5)   = interp1( Input.Geom(:,2), Input.Geom(:,5), sections_LE(j,2) );

                sections_LE(j+1,2) = Input.EngineParts(1,i).Position(2) + Input.EngineParts(1,i).Diameter/6;
                sections_LE(j+1,4) = interp1( Input.Geom(:,2), Input.Geom(:,4), sections_LE(j+1,2) );
                sections_LE(j+1,1) = interp1( Input.Geom(:,2), Input.Geom(:,1), sections_LE(j+1,2) );
                sections_LE(j+1,3) = interp1( Input.Geom(:,2), Input.Geom(:,3), sections_LE(j+1,2) );
                sections_LE(j+1,5) = interp1( Input.Geom(:,2), Input.Geom(:,5), sections_LE(j+1,2) );

                j = j + 2;

                LE_trunks = LE_trunks + 1;

            end
        end
    end
    
    
    sections_LE(j,2) = Input.WingPart.Span/2 * LE_stop;
    sections_LE(j,4) = interp1( Input.Geom(:,2), Input.Geom(:,4), sections_LE(j,2) );
    sections_LE(j,1) = interp1( Input.Geom(:,2), Input.Geom(:,1), sections_LE(j,2) );
    sections_LE(j,3) = interp1( Input.Geom(:,2), Input.Geom(:,3), sections_LE(j,2) );
    sections_LE(j,5) = interp1( Input.Geom(:,2), Input.Geom(:,5), sections_LE(j,2) );
    
    
    % Check wether kinks are present in current LE device area
    ct      = 1;
    
    
    if length(Input.Geom(:,1)) ~= 2
    
        for i = 1:(length(Input.Geom(:,1))-2)
    
            for j = 1:LE_trunks

                sel = j*2;

                if and( Input.Geom(i+1,2) > sections_LE(sel-1,2) , Input.Geom(i+1,2) < sections_LE(sel,2) )

                    Geom_LE(ct,:)  = sections_LE(sel-1,:);
                    ct = ct+1;
                    Geom_LE(ct,:)  = Input.Geom(i+1,:);
                    ct = ct+1;
                    Geom_LE(ct,:)  = Input.Geom(i+1,:);
                    ct = ct+1;
                    Geom_LE(ct,:)  = sections_LE(sel,:);
                    ct = ct+1;

                else

                    Geom_LE(ct,:)  = sections_LE(sel-1,:);
                    ct = ct+1;
                    Geom_LE(ct,:)  = sections_LE(sel,:);
                    ct = ct+1;

                end

            end
        end
    
    else 
        
        Geom_LE = sections_LE;
        
    end
    
    % Number of trunks with kink section
    LE_trunks_k = length(Geom_LE(:,1))/2;
        
    
    % LE flapped wing area
    Swf_LE    = 0;
    
    for i = 1:LE_trunks_k
        j      = 2*i;
        Swf_LE = Swf_LE + sum( Geom_LE(j-1:j,4) ) * ( Geom_LE(j,2) - Geom_LE(j-1,2) );
    end
    
    % LE flapped wing area ratio
    Swf_S_LE   = Swf_LE / S;
    
    
    %% Calculate the maximum reference wing flapped surface for TE devices
    
    clear Geom_TE
    
    % The TE devices are defined to be located starting at 40cm from the
    % side of the fuselage width
    Geom_TE(1,2) = (Input.FuselagePart.Width/2*1.3);
    Geom_TE(1,4) = interp1( Input.Geom(:,2), Input.Geom(:,4), Geom_TE(1,2) );
    Geom_TE(1,1) = interp1( Input.Geom(:,2), Input.Geom(:,1), Geom_TE(1,2) );
    Geom_TE(1,3) = interp1( Input.Geom(:,2), Input.Geom(:,3), Geom_TE(1,2) );
    Geom_TE(1,5) = interp1( Input.Geom(:,2), Input.Geom(:,5), Geom_TE(1,2) );
    
    
    sel_TE = find( Input.Geom(:,2) < Input.Geom(end,2) * TE_stop  );
    
    t = 2;
    
    for i = 1:length(sel_TE)
        
        if Input.Geom(sel_TE(i),2) > Geom_TE(1,2) 
            
            Geom_TE(t,:)  = Input.Geom(sel_TE(i),:);
            t = t+1;
            
        end
    end
    
    % Number of section for TE devices
    TE_sec = length(Geom_TE(:,1)) + 1;
    
    Geom_TE(TE_sec,2) = Input.Geom(end,2)*TE_stop;
    Geom_TE(TE_sec,4) = interp1( Input.Geom(:,2), Input.Geom(:,4), Geom_TE(TE_sec,2) );
    Geom_TE(TE_sec,1) = interp1( Input.Geom(:,2), Input.Geom(:,1), Geom_TE(TE_sec,2) );
    Geom_TE(TE_sec,3) = interp1( Input.Geom(:,2), Input.Geom(:,3), Geom_TE(TE_sec,2) );
    Geom_TE(TE_sec,5) = interp1( Input.Geom(:,2), Input.Geom(:,5), Geom_TE(TE_sec,2) );
    
    % TE flapped wing area
    Swf_TE    = sum( ( Geom_TE(1:end-1,4) + Geom_TE(2:end,4) ) .* ...
                     ( Geom_TE(2:end,2)   - Geom_TE(1:end-1,2) )   );
    
    % TE flapped wing area ratio
    Swf_S_TE   = Swf_TE / S;
  
    %% Plotting wing geometry with engines and HLD
    
    if strcmpi(Input.flap_comb,'combined') && strcmpi(Input.plotting,'yes')
        
        figure
        plot(   Input.Geom(:,1)+Input.WingPart.Position(1), Input.Geom(:,2),...
                Input.Geom(:,1)+Input.Geom(:,4)+Input.WingPart.Position(1), Input.Geom(:,2),'b')
        hold on
        plot(   [ Input.Geom(1,1)+Input.WingPart.Position(1)-6  Input.Geom(end,1)+Input.Geom(end,4)+Input.WingPart.Position(1)+7 ] ,...
                [ Input.FuselagePart.Width/2  Input.FuselagePart.Width/2 ],':k')
        
        plot(   [ Input.Geom(1,1)+Input.WingPart.Position(1)-6  Input.Geom(end,1)+Input.Geom(end,4)+Input.WingPart.Position(1)+7 ] ,...
                [ 0  0 ],'-.k')
            
            
        for i = 1:length(Input.Geom(:,1))
            plot(  [Input.Geom(i,1)+Input.WingPart.Position(1) Input.Geom(i,1)+Input.Geom(i,4)+Input.WingPart.Position(1)],  [Input.Geom(i,2) Input.Geom(i,2)]  )
        end
        
        for i = 1:Input.Neng
            
            if Input.EngineParts(1,i).Position(2) > (Input.FuselagePart.Width/2+0.10)
                
                if strcmpi(Input.EngineParts(1,i).Type,'TurboProp')
                    plot(   [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1) ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:',...
                        [ Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length/14  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length/14 ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:',...
                        [ Input.EngineParts(i).Position(1) Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length/14 ],...
                        [ Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2  ],'k:',...
                        [ Input.EngineParts(i).Position(1) Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length/14 ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2 Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  ],'k:',...
                        [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1) ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/8  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/8 ],'k:',...
                        [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/8 Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/8 ],'k:',...
                        [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                        [ Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/8  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/8 ],'k:',...
                        [ Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/8  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/8 ],'k:' );
                else
                    plot(   [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1) ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:',...
                        [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2 ],'k:',...
                        [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                        [ Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:',...
                        [ Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:' );
                end
            end
        end
        
        for i = 1:LE_trunks_k
            j = 2*i;
            plot(   Geom_LE(j-1:j,1)+Geom_LE(j-1:j,4)*cf_c_LE+Input.WingPart.Position(1), Geom_LE(j-1:j,2), 'r',...
                [ Geom_LE(j-1,1) Geom_LE(j-1,1)+Geom_LE(j-1,4)*cf_c_LE ]+Input.WingPart.Position(1) , [Geom_LE(j-1,2) Geom_LE(j-1,2)] ,'r',...
                [ Geom_LE(j,1) Geom_LE(j,1)+Geom_LE(j,4)*cf_c_LE ]+Input.WingPart.Position(1) , [Geom_LE(j,2) Geom_LE(j,2)] ,'r');
        end
        
        plot( Geom_TE(:,1) + (1-cf_c_TE)*Geom_TE(:,4) + Input.WingPart.Position(1), Geom_TE(:,2) , 'm' )
        
        for i = 1:TE_sec
            plot( [ (1-cf_c_TE) 1 ] * Geom_TE(i,4) + Input.WingPart.Position(1) + Geom_TE(i,1), [ Geom_TE(i,2) Geom_TE(i,2) ] , 'm' )
        end
        
        axis equal
        hold off
        
    elseif strcmpi(Input.flap_comb,'TEonly') && strcmpi(Input.plotting,'yes')
        
        figure
        plot(   Input.Geom(:,1)+Input.WingPart.Position(1), Input.Geom(:,2),...
            Input.Geom(:,1)+Input.Geom(:,4)+Input.WingPart.Position(1), Input.Geom(:,2),'b')
        hold on
        plot(   [ Input.Geom(1,1)+Input.WingPart.Position(1)-6  Input.Geom(end,1)+Input.Geom(end,4)+Input.WingPart.Position(1)+7 ] ,...
            [ Input.FuselagePart.Width/2  Input.FuselagePart.Width/2 ],':k')
        
        for i = 1:length(Input.Geom(:,1))
            plot(  [Input.Geom(i,1)+Input.WingPart.Position(1) Input.Geom(i,1)+Input.Geom(i,4)+Input.WingPart.Position(1)],  [Input.Geom(i,2) Input.Geom(i,2)]  )
        end
        
        for i = 1:Input.Neng
            if Input.EngineParts(1,i).Position(2) > (Input.FuselagePart.Width/2+0.10)
                
                if strcmpi(Input.EngineParts(1,i).Type,'TurboProp')
                    plot(   [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1) ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:',...
                        [ Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length/14  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length/14 ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:',...
                        [ Input.EngineParts(i).Position(1) Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length/14 ],...
                        [ Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2  ],'k:',...
                        [ Input.EngineParts(i).Position(1) Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length/14 ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2 Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  ],'k:',...
                        [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1) ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/8  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/8 ],'k:',...
                        [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/8 Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/8 ],'k:',...
                        [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                        [ Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/8  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/8 ],'k:',...
                        [ Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/8  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/8 ],'k:' );
                else
                    plot(   [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1) ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:',...
                        [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2 ],'k:',...
                        [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                        [ Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:',...
                        [ Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                        [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:' );
                end
            end
        end
        
        plot( Geom_TE(:,1) + (1-cf_c_TE)*Geom_TE(:,4) + Input.WingPart.Position(1), Geom_TE(:,2) , 'm' )
        
        for i = 1:TE_sec
            plot( [ (1-cf_c_TE) 1 ] * Geom_TE(i,4) + Input.WingPart.Position(1) + Geom_TE(i,1), [ Geom_TE(i,2) Geom_TE(i,2) ] , 'm' )
        end
        
    elseif strcmpi(Input.flap_comb,'LEonly') && strcmpi(Input.plotting,'yes')
        figure
        plot(   Input.Geom(:,1)+Input.WingPart.Position(1), Input.Geom(:,2),...
            Input.Geom(:,1)+Input.Geom(:,4)+Input.WingPart.Position(1), Input.Geom(:,2),'b')
        hold on
        plot(   [ Input.Geom(1,1)+Input.WingPart.Position(1)-6  Input.Geom(end,1)+Input.Geom(end,4)+Input.WingPart.Position(1)+7 ] ,...
            [ Input.FuselagePart.Width/2  Input.FuselagePart.Width/2 ],':k')
        
        for i = 1:length(Input.Geom(:,1))
            plot(  [Input.Geom(i,1)+Input.WingPart.Position(1) Input.Geom(i,1)+Input.Geom(i,4)+Input.WingPart.Position(1)],  [Input.Geom(i,2) Input.Geom(i,2)]  )
        end
        
        for i = 1:Input.Neng
            
          if Input.EngineParts(1,i).Position(2) > (Input.FuselagePart.Width/2+0.10)
                
                if strcmpi(Input.EngineParts(1,i).Type,'TurboProp')
                    plot(   [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1) ],...
                            [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:',...
                            [ Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length/14  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length/14 ],...
                            [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:',...
                            [ Input.EngineParts(i).Position(1) Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length/14 ],...
                            [ Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2  ],'k:',...
                            [ Input.EngineParts(i).Position(1) Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length/14 ],...
                            [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2 Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  ],'k:',...
                            [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1) ],...
                            [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/8  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/8 ],'k:',...
                            [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                            [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/8  Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/8 ],'k:',...
                            [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                            [ Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/8  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/8 ],'k:',...
                            [ Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                            [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/8  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/8 ],'k:' );
                else
                    plot(   [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1) ],...
                            [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:',...
                            [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                            [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2 ],'k:',...
                            [ Input.EngineParts(i).Position(1)  Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                            [ Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:',...
                            [ Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length Input.EngineParts(i).Position(1)+Input.EngineParts(i).Length ],...
                            [ Input.EngineParts(i).Position(2)-Input.EngineParts(i).Diameter/2  Input.EngineParts(i).Position(2)+Input.EngineParts(i).Diameter/2 ],'k:' );
                end
                
          end
            
        end
        
        for i = 1:LE_trunks_k
            j = 2*i;
            plot(   Geom_LE(j-1:j,1)+Geom_LE(j-1:j,4)*cf_c_LE+Input.WingPart.Position(1), Geom_LE(j-1:j,2), 'r',...
                [ Geom_LE(j-1,1) Geom_LE(j-1,1)+Geom_LE(j-1,4)*cf_c_LE ]+Input.WingPart.Position(1) , [Geom_LE(j-1,2) Geom_LE(j-1,2)] ,'r',...
                [ Geom_LE(j,1) Geom_LE(j,1)+Geom_LE(j,4)*cf_c_LE ]+Input.WingPart.Position(1) , [Geom_LE(j,2) Geom_LE(j,2)] ,'r');
        end
        
    end
    
    
    %% Calculate delta CLmax required for both landing and take-off
    
    delta_CL_to    = Input.Performance.CLmaxTakeoff  - ( Input.CLmax_plain.CLmax - Input.CLmaxSafetyMargin ) ;
    delta_CL_land  = Input.Performance.CLmaxLanding  - ( Input.CLmax_plain.CLmax - Input.CLmaxSafetyMargin ) ;
    
    %% Load TE flap deflection data
    
    if exist('flap_deflection.mat','file')
        load('flap_deflection.mat')
    else
        error('ErrorTests:convertTest',...
            '-> "flap_deflection.mat" not found');
    end
    
    % For plain flaps
    dCl_TE_plain_land   = 0.9;
    dCl_TE_plain_to     = 0.9 * 0.7;
    
    % For slotted flaps
    dCl_TE_slotted_land = 1.3;
    dCl_TE_slotted_to   = 1.3 * 0.7;
    
    % For fowler flaps
    delta_f_land        = 40;
    delta_c_c_f_land    = interp1( hld_4a(:,1) , hld_4a(:,2) , delta_f_land );
    c_ratio_land        = 1 + delta_c_c_f_land * cf_c_TE;
    c_ratio_land_fowler = c_ratio_land;
    dCl_TE_fowler_land  = 1.3 * c_ratio_land;
    
    delta_f_to          = 15;
    delta_c_c_f_to      = interp1( hld_4a(:,1) , hld_4a(:,2) , delta_f_to );
    c_ratio_to          = 1 + delta_c_c_f_to * cf_c_TE;
    c_ratio_to_fowler   = c_ratio_to;
    dCl_TE_fowler_to    = 1.3 * c_ratio_to;
    
    % Double slotted flaps
    delta_f_land        = 50;
    delta_c_c_f_land    = interp1( hld_4b(:,1) , hld_4b(:,2) , delta_f_land );
    c_ratio_land        = 1 + delta_c_c_f_land * cf_c_TE;
    c_ratio_land_double = c_ratio_land;
    dCl_TE_double_land  = 1.6 * c_ratio_land;
    
    delta_f_to          = 20;
    delta_c_c_f_to      = interp1( hld_4b(:,1) , hld_4b(:,2) , delta_f_to );
    c_ratio_to          = 1 + delta_c_c_f_to * cf_c_TE;
    c_ratio_to_double   = c_ratio_to;
    dCl_TE_double_to    = 1.6 * c_ratio_to;
    
    % Triple slotted flaps - landing
    delta_f_land        = 40;
    delta_c_c_f_land    = interp1( hld_4b(:,1) , hld_4b(:,2) , delta_f_land );
    c_ratio_land        = 1 + delta_c_c_f_land * cf_c_TE;
    c_ratio_land_triple = c_ratio_land;
    dCl_TE_triple_land  = 1.9 * c_ratio_land;
    
    delta_f_to          = 20;
    delta_c_c_f_to      = interp1( hld_4b(:,1) , hld_4b(:,2) , delta_f_to );
    c_ratio_to          = 1 + delta_c_c_f_to * cf_c_TE;
    c_ratio_to_triple   = c_ratio_to;
    dCl_TE_triple_to    = 1.9 * c_ratio_to;
    
    
    % Trailing edge hinge line
    lambda_TEh = atand(   (  ( Input.Geom(end,1) + Input.Geom(end,4) * (1-cf_c_TE) ) - ...
                             ( Input.Geom(1,1)   + Input.Geom(1,4)   * (1-cf_c_TE) )   )  / ...
                            (  Input.Geom(end,2) -  Input.Geom(1,2) )   );
    
    
    % Delta CL values for each flap type
    deltaCL_TE_plain_land   = K_lambda * Swf_S_TE * cosd(lambda_TEh) * dCl_TE_plain_land;
    deltaCL_TE_plain_to     = K_lambda * Swf_S_TE * cosd(lambda_TEh) * dCl_TE_plain_to;
    
    deltaCL_TE_slotted_land = K_lambda * Swf_S_TE * cosd(lambda_TEh) * dCl_TE_slotted_land;
    deltaCL_TE_slotted_to   = K_lambda * Swf_S_TE * cosd(lambda_TEh) * dCl_TE_slotted_to;
    
    deltaCL_TE_fowler_land = K_lambda * Swf_S_TE * cosd(lambda_TEh) * dCl_TE_fowler_land;
    deltaCL_TE_fowler_to   = K_lambda * Swf_S_TE * cosd(lambda_TEh) * dCl_TE_fowler_to;
    
    deltaCL_TE_double_land = K_lambda * Swf_S_TE * cosd(lambda_TEh) * dCl_TE_double_land;
    deltaCL_TE_double_to   = K_lambda * Swf_S_TE * cosd(lambda_TEh) * dCl_TE_double_to;
    
    deltaCL_TE_triple_land = K_lambda * Swf_S_TE * cosd(lambda_TEh) * dCl_TE_triple_land;
    deltaCL_TE_triple_to   = K_lambda * Swf_S_TE * cosd(lambda_TEh) * dCl_TE_triple_to;
    
    % Listing all deltaCL data for TE into structure
    deltaCL_TE.list   = {'none','plain','slotted','fowler','double','triple'};
    deltaCL_TE.land   = [  0  deltaCL_TE_plain_land  deltaCL_TE_slotted_land  deltaCL_TE_fowler_land  deltaCL_TE_double_land  deltaCL_TE_triple_land   ];
    deltaCL_TE.to     = [  0  deltaCL_TE_plain_to    deltaCL_TE_slotted_to    deltaCL_TE_fowler_to    deltaCL_TE_double_to    deltaCL_TE_triple_to     ];
    
    
    %% Calculate the delta_Cl_max value for each LE HLD
    
    % For slot devices
    dCl_LE_slot_land   = 0.2;
    dCl_LE_slot_to     = 0.2 * 0.7;
    
    % For flap devices - drooping nose
    dCl_LE_flap_land   = 0.3;
    dCl_LE_flap_to     = 0.3 * 0.7;
    
    % For kruger devices
    dCl_LE_kruger_land   = 0.3;
    dCl_LE_kruger_to     = 0.3 * 0.7;
    
    % For slat devices
    dCl_LE_slat_land   = 0.4 * 1.08;
    dCl_LE_slat_to     = 0.4 * 1.08 * 0.7;
    
    % Trailing edge hinge line
    lambda_LEh = atand(   (  ( Input.Geom(end,1) + Input.Geom(end,4) * cf_c_LE ) - ...
                             ( Input.Geom(1,1)   + Input.Geom(1,4)   * cf_c_LE )   )  / ...
                            (  Input.Geom(end,2) -  Input.Geom(1,2) )   );
    
    % Delta CL values for each LE type
    deltaCL_LE_slot_land   = K_lambda * Swf_S_LE * cosd(lambda_LEh) * dCl_LE_slot_land;
    deltaCL_LE_slot_to     = K_lambda * Swf_S_LE * cosd(lambda_LEh) * dCl_LE_slot_to;
    
    deltaCL_LE_flap_land   = K_lambda * Swf_S_LE * cosd(lambda_LEh) * dCl_LE_flap_land;
    deltaCL_LE_flap_to     = K_lambda * Swf_S_LE * cosd(lambda_LEh) * dCl_LE_flap_to;
    
    deltaCL_LE_kruger_land = K_lambda * Swf_S_LE * cosd(lambda_LEh) * dCl_LE_kruger_land;
    deltaCL_LE_kruger_to   = K_lambda * Swf_S_LE * cosd(lambda_LEh) * dCl_LE_kruger_to;
    
    deltaCL_LE_slat_land   = K_lambda * Swf_S_LE * cosd(lambda_LEh) * dCl_LE_slat_land;
    deltaCL_LE_slat_to     = K_lambda * Swf_S_LE * cosd(lambda_LEh) * dCl_LE_slat_to;
    
    % Listing all deltaCL data for LE into structure
    deltaCL_LE.list   = {'none','slot','flap','kruger','slat'};
    deltaCL_LE.land   = [  0  deltaCL_LE_slot_land  deltaCL_LE_flap_land deltaCL_LE_kruger_land deltaCL_LE_slat_land ];
    deltaCL_LE.to     = [  0  deltaCL_LE_slot_to    deltaCL_LE_flap_to   deltaCL_LE_kruger_to   deltaCL_LE_slat_to   ];
    
    
    %% Combination of HLD of TE and LE
    
    delta_CL_land_combi = zeros( length(deltaCL_TE.land), length(deltaCL_LE.land) );
    delta_CL_to_combi   = zeros( length(deltaCL_TE.to),   length(deltaCL_LE.to)   );
    
    for i = 1:length(deltaCL_TE.land)
        
        delta_CL_land_combi(i,:) = deltaCL_LE.land + deltaCL_TE.land(i) ;
        delta_CL_to_combi(i,:)   = deltaCL_LE.to   + deltaCL_TE.to(i)   ;
        
    end
    
    sel_dCL_LE_land = 0;
    sel_dCL_TE_land = 0;
    sel_dCL_LE_to   = 0;
    sel_dCL_TE_to   = 0;
    
    % Find optimal configurations for Takeoff and Landing
    if strcmpi(Input.flap_comb,'Combined')
        
        land_options =  delta_CL_land_combi >= delta_CL_land  ;
        to_options   =  delta_CL_to_combi   >= delta_CL_to    ;
        
        pref_sel     = [    30  29  28  27  26
                            25  24  23  22  21
                            20  19  18  17  16
                            15  14  13  12  11
                            10   9   8   7   6
                             5   4   3   2   1   ];
        
        win_land     = land_options .* pref_sel;
        win_to       = to_options   .* pref_sel;
        
        NUM_land     = max(max(win_land));
        NUM_to       = max(max(win_to));
        
        NUM_smallest = min([ NUM_land NUM_to ]);
        
        [r_sel, c_sel]   = find(win_land==NUM_smallest);
        
        if NUM_smallest == 0;
            
            warning('WarnTests:convertTest','No combination of LE and TE devices found to reach the required delta CLmax for landing and/or take-off')
            sel_LE_dev      = deltaCL_LE.list(1);
            sel_TE_dev      = deltaCL_TE.list(1);
            sel_dCL_LE_land = deltaCL_LE.land(1);
            sel_dCL_TE_land = deltaCL_TE.land(1);
            sel_dCL_LE_to   = deltaCL_LE.to(1);
            sel_dCL_TE_to   = deltaCL_TE.to(1);
            feasibility     = false;
            
        else
            
            sel_LE_dev      = deltaCL_LE.list(c_sel);
            sel_TE_dev      = deltaCL_TE.list(r_sel);
            sel_dCL_LE_land = deltaCL_LE.land(c_sel);
            sel_dCL_TE_land = deltaCL_TE.land(r_sel);
            sel_dCL_LE_to   = deltaCL_LE.to(c_sel);
            sel_dCL_TE_to   = deltaCL_TE.to(r_sel);
            feasibility     = true;
            
        end
        
    elseif strcmpi(Input.flap_comb,'LEonly')
        
        land_options =  deltaCL_LE.land >= delta_CL_land  ;
        to_options   =  deltaCL_LE.to   >= delta_CL_to    ;
        
        pref_sel     = [  5   4   3   2   1  ];
        
        win_land     = land_options .* pref_sel;
        win_to       = to_options   .* pref_sel;
        
        NUM_land     = max(win_land);
        NUM_to       = max(win_to);
        
        NUM_smallest = min([ NUM_land NUM_to ]);
        
        if NUM_smallest == 0;
            warning('WarnTests:convertTest','LE devices only are not capable to reach the required delta CLmax for landing and/or take-off')
            sel_LE_dev      = deltaCL_LE.list(1);
            sel_TE_dev      = deltaCL_TE.list(1);
            sel_dCL_LE_land = deltaCL_LE.land(1);
            sel_dCL_TE_land = deltaCL_TE.land(1);
            sel_dCL_LE_to   = deltaCL_LE.to(1);
            sel_dCL_TE_to   = deltaCL_TE.to(1);
            feasibility     = false;
            
        else
            [r_sel, c_sel]  = find(win_land==NUM_smallest);
            sel_LE_dev      = deltaCL_LE.list(c_sel);
            sel_TE_dev      = deltaCL_TE.list(r_sel);
            sel_dCL_LE_land = deltaCL_LE.land(c_sel);
            sel_dCL_TE_land = deltaCL_TE.land(r_sel);
            sel_dCL_LE_to   = deltaCL_LE.to(c_sel);
            sel_dCL_TE_to   = deltaCL_TE.to(r_sel);
            feasibility     = true;
        end
        
    elseif strcmpi(Input.flap_comb,'TEonly')
        
        land_options =  deltaCL_TE.land >= delta_CL_land  ;
        to_options   =  deltaCL_TE.to   >= delta_CL_to    ;
        
        pref_sel     = [  6   5   4   3   2   1  ];
        
        win_land     = land_options .* pref_sel;
        win_to       = to_options   .* pref_sel;
        
        NUM_land     = max(win_land);
        NUM_to       = max(win_to);
        
        NUM_smallest = min([ NUM_land NUM_to ]);
        
        if NUM_smallest == 0;
            
            warning('WarnTests:convertTest','TE devices only are not capable to reach the required delta CLmax for landing and/or take-off')
            sel_LE_dev      = deltaCL_LE.list(1);
            sel_TE_dev      = deltaCL_TE.list(1);
            sel_dCL_LE_land = deltaCL_LE.land(1);
            sel_dCL_TE_land = deltaCL_TE.land(1);
            sel_dCL_LE_to   = deltaCL_LE.to(1);
            sel_dCL_TE_to   = deltaCL_TE.to(1);
            feasibility     = false;
            
        else
            
            [r_sel, c_sel]  = find(win_land==NUM_smallest);
            sel_LE_dev      = deltaCL_LE.list(r_sel);
            sel_TE_dev      = deltaCL_TE.list(c_sel);
            sel_dCL_LE_land = deltaCL_LE.land(r_sel);
            sel_dCL_TE_land = deltaCL_TE.land(c_sel);
            sel_dCL_LE_to   = deltaCL_LE.to(r_sel);
            sel_dCL_TE_to   = deltaCL_TE.to(c_sel);
            feasibility     = true;            
            
        end
        
    end
    
   
    %% Output definition
    
    % Flapped area portion wrt total wing area for both LE and TE devices    
    Output.LeadingEdgeFlapArea  = Swf_S_LE;
    Output.TrailingEdgeFlapArea = Swf_S_TE;
    
    % Listing of all LE/TE devices delta_CL production for both landing and TO
    Output.deltaCL_LEdev        = deltaCL_LE;
    Output.deltaCL_TEdev        = deltaCL_TE;
    
    % Flap to chord ratio for LE/TE devices
    Output.ChordRatioTE         = cf_c_TE;
    Output.ChordRatioLE         = cf_c_LE;
    
    % Required delta CL for landing/take-off
    Output.deltaCLreqLanding    = delta_CL_land;
    Output.deltaCLreqTakeoff    = delta_CL_to;
    
    % CLmax plain wing
    Output.CLmaxPlainWing       = Input.CLmax_plain;
    
    % Safety margin for CLmax calculation with HLD
    Output.CLmaxSafetyMargin    = Input.CLmaxSafetyMargin;
    
    % Type of HLD configuration
    Output.HLDfeasibility       = feasibility;
    Output.HLDconfiguration     = Input.flap_comb;
    Output.LEtype               = sel_LE_dev;
    Output.TEtype               = sel_TE_dev;
    
    % deltaCL values obtained using LE/TE devices for landing and take-off
    Output.dCL_LE_land          = sel_dCL_LE_land;
    Output.dCL_TE_land          = sel_dCL_TE_land;
    Output.dCL_LE_to            = sel_dCL_LE_to;
    Output.dCL_TE_to            = sel_dCL_TE_to;
    
    % Initialize autout
    Output.TE_c_ratio_to        = 1;
    Output.TE_c_ratio_land      = 1;
    Output.LE_c_ratio_to        = 1;
    Output.LE_c_ratio_land      = 1;
    Output.delta_f_to           = 0;
    Output.delta_f_land         = 0;
        
    
    % Flap deflections of TE/LE devices  :  'none','plain','slotted','fowler','double','triple'
    if strcmpi(sel_TE_dev,'plain')
        Output.delta_f_to   = 20;
        Output.delta_f_land = 60;
    elseif strcmpi(sel_TE_dev,'slotted')
        Output.delta_f_to   = 20;
        Output.delta_f_land = 40;
    elseif strcmpi(sel_TE_dev,'fowler')
        Output.delta_f_to      = 15;
        Output.delta_f_land    = 40;
        Output.TE_c_ratio_to   = c_ratio_to_fowler;
        Output.TE_c_ratio_land = c_ratio_land_fowler;
    elseif strcmpi(sel_TE_dev,'double')
        Output.delta_f_to   = 20;
        Output.delta_f_land = 50;
        Output.TE_c_ratio_to   = c_ratio_to_double;
        Output.TE_c_ratio_land = c_ratio_land_double;
    elseif strcmpi(sel_TE_dev,'triple')
        Output.delta_f_to   = 20;
        Output.delta_f_land = 40;
        Output.TE_c_ratio_to   = c_ratio_to_triple;
        Output.TE_c_ratio_land = c_ratio_land_triple;
    end
    
    Output.Swf_LE      = Swf_LE;
    Output.Swf_TE      = Swf_TE;
    
    % TE flap wing area with extracted HLD
    Output.Swf_TE_land = sum( ( Geom_TE(1:end-1,4) + Geom_TE(2:end,4) ) * Output.TE_c_ratio_land .* ...
        ( Geom_TE(2:end,2)   - Geom_TE(1:end-1,2) )   );
    Output.Swf_TE_to   = sum( ( Geom_TE(1:end-1,4) + Geom_TE(2:end,4) ) * Output.TE_c_ratio_to .* ...
        ( Geom_TE(2:end,2)   - Geom_TE(1:end-1,2) )   );
    
    Output.Swf_TE_land_ExtendedPart = Output.Swf_TE_land - Swf_TE;
    Output.Swf_TE_to_ExtendedPart   = Output.Swf_TE_to   - Swf_TE;
    
    Output.Swf  = S;
    
    % LE flap wing area with extracted HLD (only affected by slats)
    if strcmpi(sel_LE_dev,'slat')
        
        Output.LE_c_ratio_to   = 1.08;
        Output.LE_c_ratio_land = 1.08;
        
        Swf_LE_ext = 0;
        
        for i = 1:LE_trunks_k
            j      = 2*i;
            Swf_LE_ext = Swf_LE_ext + sum( Geom_LE(j-1:j,4) * Output.LE_c_ratio_to ) * ( Geom_LE(j,2) - Geom_LE(j-1,2) );
        end
        
    else
        
        Swf_LE_ext = Swf_LE;
        
    end
    
    Output.Swf_LE_land_ExtendedPart = Swf_LE_ext - Swf_LE;
    Output.Swf_LE_to_ExtendedPart   = Swf_LE_ext - Swf_LE;
    Output.Swf_LE_land              = Swf_LE_ext;
    Output.Swf_LE_to                = Swf_LE_ext;
    
    if exist('Geom_LE','var')
        Output.Geom_LE     = Geom_LE;
    end
    
    if exist('Geom_TE','var')
        Output.Geom_TE     = Geom_TE;
    end
    
    % Hinge line of TE and LE flaps
    Output.HingeAngleTE    = lambda_TEh;
    Output.HingeAngleLE    = lambda_LEh;
    
    
end
