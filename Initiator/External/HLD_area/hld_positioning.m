function Output = hld_positioning(Input)
% This function analyzes the available wing area that can be used for high
% lift devices on the given wing. 

    % c_f/c based on front and rear spar positions
    cf_c_TE  = 1 - ( Input.SparPos(2) + 0.05 );
    cf_c_LE  = Input.SparPos(1) - 0.05;
    
    % Reference wing area
    S        = Input.WingPart.planform;
    
    % Spanwise position in percentage until there the TE/LE devices go
    TE_stop  = Input.SpanwiseEndTEflaps;
    LE_stop  = Input.SpanwiseEndLEflaps;
    
    %% Calculate the reference wing flapped surface for LE devices
    
    sections_LE(1,2) = (Input.FuselagePart.Diameter/2*1.3);
    sections_LE(1,4) = interp1( Input.Geom(:,2), Input.Geom(:,4), sections_LE(1,2) );
    sections_LE(1,1) = interp1( Input.Geom(:,2), Input.Geom(:,1), sections_LE(1,2) );
    sections_LE(1,3) = interp1( Input.Geom(:,2), Input.Geom(:,3), sections_LE(1,2) );
    sections_LE(1,5) = interp1( Input.Geom(:,2), Input.Geom(:,5), sections_LE(1,2) );
    
    j = 2;
    
     % Initialize Number of trunks with LE devices
    LE_trunks = 1;
    
    for i = 1:Input.Neng
        if Input.EngineParts{i}.Position(2) > (Input.FuselagePart.Diameter/2+0.5)
            if strcmpi(Input.Eng_loc{i},'Wing')
            
                sections_LE(j,2)   = Input.EngineParts{i}.Position(2) - Input.EngineParts{i}.Diameter/6;
                sections_LE(j,4)   = interp1( Input.Geom(:,2), Input.Geom(:,4), sections_LE(j,2) );
                sections_LE(j,1)   = interp1( Input.Geom(:,2), Input.Geom(:,1), sections_LE(j,2) );
                sections_LE(j,3)   = interp1( Input.Geom(:,2), Input.Geom(:,3), sections_LE(j,2) );
                sections_LE(j,5)   = interp1( Input.Geom(:,2), Input.Geom(:,5), sections_LE(j,2) );

                sections_LE(j+1,2) = Input.EngineParts{i}.Position(2) + Input.EngineParts{i}.Diameter/6;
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
    Geom_TE(1,2) = (Input.FuselagePart.Diameter/2*1.3);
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
                [ Input.FuselagePart.Diameter/2  Input.FuselagePart.Diameter/2 ],':k')
        
        plot(   [ Input.Geom(1,1)+Input.WingPart.Position(1)-6  Input.Geom(end,1)+Input.Geom(end,4)+Input.WingPart.Position(1)+7 ] ,...
                [ 0  0 ],'-.k')
            
            
        for i = 1:length(Input.Geom(:,1))
            plot(  [Input.Geom(i,1)+Input.WingPart.Position(1) Input.Geom(i,1)+Input.Geom(i,4)+Input.WingPart.Position(1)],  [Input.Geom(i,2) Input.Geom(i,2)]  )
        end
        
        for i = 1:Input.Neng
            
            if Input.EngineParts{i}.Position(2) > (Input.FuselagePart.Diameter/2+0.10)
                
                if strcmpi(Input.EngineParts{i}.Type,'TurboProp')
                    plot(   [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1) ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length/14  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length/14 ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:',...
                        [ Input.EngineParts{i}.Position(1) Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length/14 ],...
                        [ Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2  ],'k:',...
                        [ Input.EngineParts{i}.Position(1) Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length/14 ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2 Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  ],'k:',...
                        [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1) ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/8  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/8 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/8 Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/8 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                        [ Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/8  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/8 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/8  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/8 ],'k:' );
                else
                    plot(   [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1) ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                        [ Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:' );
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
            [ Input.FuselagePart.Diameter/2  Input.FuselagePart.Diameter/2 ],':k')
        
        for i = 1:length(Input.Geom(:,1))
            plot(  [Input.Geom(i,1)+Input.WingPart.Position(1) Input.Geom(i,1)+Input.Geom(i,4)+Input.WingPart.Position(1)],  [Input.Geom(i,2) Input.Geom(i,2)]  )
        end
        
        for i = 1:Input.Neng
            if Input.EngineParts{i}.Position(2) > (Input.FuselagePart.Diameter/2+0.10)
                
                if strcmpi(Input.EngineParts{i}.Type,'TurboProp')
                    plot(   [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1) ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length/14  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length/14 ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:',...
                        [ Input.EngineParts{i}.Position(1) Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length/14 ],...
                        [ Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2  ],'k:',...
                        [ Input.EngineParts{i}.Position(1) Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length/14 ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2 Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  ],'k:',...
                        [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1) ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/8  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/8 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/8 Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/8 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                        [ Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/8  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/8 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/8  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/8 ],'k:' );
                else
                    plot(   [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1) ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                        [ Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:',...
                        [ Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                        [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:' );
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
            [ Input.FuselagePart.Diameter/2  Input.FuselagePart.Diameter/2 ],':k')
        
        for i = 1:length(Input.Geom(:,1))
            plot(  [Input.Geom(i,1)+Input.WingPart.Position(1) Input.Geom(i,1)+Input.Geom(i,4)+Input.WingPart.Position(1)],  [Input.Geom(i,2) Input.Geom(i,2)]  )
        end
        
        for i = 1:Input.Neng
            
          if Input.EngineParts{i}.Position(2) > (Input.FuselagePart.Diameter/2+0.10)
                
                if strcmpi(Input.EngineParts{i}.Type,'TurboProp')
                    plot(   [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1) ],...
                            [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:',...
                            [ Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length/14  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length/14 ],...
                            [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:',...
                            [ Input.EngineParts{i}.Position(1) Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length/14 ],...
                            [ Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2  ],'k:',...
                            [ Input.EngineParts{i}.Position(1) Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length/14 ],...
                            [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2 Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  ],'k:',...
                            [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1) ],...
                            [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/8  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/8 ],'k:',...
                            [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                            [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/8  Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/8 ],'k:',...
                            [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                            [ Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/8  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/8 ],'k:',...
                            [ Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                            [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/8  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/8 ],'k:' );
                else
                    plot(   [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1) ],...
                            [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:',...
                            [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                            [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2 ],'k:',...
                            [ Input.EngineParts{i}.Position(1)  Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                            [ Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:',...
                            [ Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length Input.EngineParts{i}.Position(1)+Input.EngineParts{i}.Length ],...
                            [ Input.EngineParts{i}.Position(2)-Input.EngineParts{i}.Diameter/2  Input.EngineParts{i}.Position(2)+Input.EngineParts{i}.Diameter/2 ],'k:' );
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
    
      
    % Trailing edge hinge line
    lambda_TEh = atand(   (  ( Input.Geom(end,1) + Input.Geom(end,4) * (1-cf_c_TE) ) - ...
                             ( Input.Geom(1,1)   + Input.Geom(1,4)   * (1-cf_c_TE) )   )  / ...
                            (  Input.Geom(end,2) -  Input.Geom(1,2) )   );   
                        
    % Trailing edge hinge line
    lambda_LEh = atand(   (  ( Input.Geom(end,1) + Input.Geom(end,4) * cf_c_LE ) - ...
                             ( Input.Geom(1,1)   + Input.Geom(1,4)   * cf_c_LE )   )  / ...
                            (  Input.Geom(end,2) -  Input.Geom(1,2) )   );
                        
    %% Output definition
    
    % Flapped area portion wrt total wing area for both LE and TE devices    
    if strcmpi(Input.flap_comb,'TEonly')
        Output.TrailingEdgeFlapArea = Swf_S_TE;
        if exist('Geom_TE','var')
            Output.Geom_TE     = Geom_TE;
        end
        Output.ChordRatioTE         = cf_c_TE;
        Output.HingeAngleTE    = lambda_TEh;
    elseif strcmpi(Input.flap_comb,'LEonly')
        Output.LeadingEdgeFlapArea  = Swf_S_LE;
        if exist('Geom_LE','var')
            Output.Geom_LE     = Geom_LE;
        end
        Output.ChordRatioLE         = cf_c_LE;
        Output.HingeAngleLE    = lambda_LEh;
    elseif strcmpi(Input.flap_comb,'Combined')
        Output.TrailingEdgeFlapArea = Swf_S_TE;
        Output.LeadingEdgeFlapArea  = Swf_S_LE;
        if exist('Geom_LE','var')
            Output.Geom_LE     = Geom_LE;
        end
        
        if exist('Geom_TE','var')
            Output.Geom_TE     = Geom_TE;
        end
         
        % Flap to chord ratio for LE/TE devices
        Output.ChordRatioTE         = cf_c_TE;
        Output.ChordRatioLE         = cf_c_LE;
        
        % Hinge line of TE and LE flaps
        Output.HingeAngleTE    = lambda_TEh;
        Output.HingeAngleLE    = lambda_LEh;
        
    end
    
    Output.Swf  = S;
    
    
end
