function project = veri_oku_moo(dosya_yolu, num_workers)
    rng(42); 

    fileID = fopen(dosya_yolu, 'r');
    if fileID == -1, error('Dosya bulunamadi: %s', dosya_yolu); end

    project.num_tasks = 0;
    while ~feof(fileID)
        line = fgetl(fileID);
        if contains(line, 'jobs (incl. supersource/sink )')
            sayilar = regexp(line, '\d+', 'match');
            project.num_tasks = str2double(sayilar{1});
            break; 
        end
    end
    frewind(fileID);

    project.durations = zeros(1, project.num_tasks);
    project.predecessors = zeros(project.num_tasks, project.num_tasks);
    project.req = zeros(project.num_tasks, 4); 

    while ~feof(fileID)
        line = fgetl(fileID);
        if contains(line, 'PRECEDENCE RELATIONS:')
            count = 0;
            while count < project.num_tasks
                data = str2num(fgetl(fileID));
                if ~isempty(data) 
                    job = data(1); num_succ = data(3);
                    if num_succ > 0
                        project.predecessors(data(4:end), job) = 1; 
                    end
                    count = count + 1;
                end
            end
        end
        if contains(line, 'REQUESTS/DURATIONS:')
            count = 0;
            while count < project.num_tasks
                data = str2num(fgetl(fileID));
                if ~isempty(data) && length(data) >= 7
                    job = data(1);
                    project.durations(job) = data(3);
                    project.req(job, :) = data(4:7); % Artik bunlar 'beceri gereksinimi'
                    count = count + 1;
                end
            end
        end
    end
    fclose(fileID);
    
    num_skills = 4;
    max_req_per_skill = max(project.req, [], 1); 
    min_required_workers = max(sum(project.req, 2)); 
    
    if num_workers < min_required_workers
        ekstra_kisi = (min_required_workers + 2) - num_workers;
        num_workers = min_required_workers + 2; 
        [~, dosya_adi, uzanti] = fileparts(dosya_yolu);
        fprintf('  -> [DİNAMİK KAPASİTE UYARISI] %s%s : Darbogaz tespit edildi! Havuza %d ekstra calisan eklendi (Yeni Toplam: %d)\n', ...
                dosya_adi, uzanti, ekstra_kisi, num_workers);
    end
    
    project.num_workers = num_workers;
    project.w_rs = 0.5 + 0.5 * rand(num_workers, num_skills); 
    project.skills = rand(num_workers, num_skills) > 0.3; 
    
    project.l_is = zeros(project.num_tasks, num_skills);
    project.h_is = zeros(project.num_tasks, num_skills);
    
    for s = 1:num_skills
        for i = 1:project.num_tasks
            if project.req(i, s) > 0
                project.l_is(i, s) = 0.1 + 0.2 * rand(); 
                project.h_is(i, s) = project.l_is(i, s) + 0.3 + 0.2 * rand(); 
                if project.h_is(i, s) > 1, project.h_is(i, s) = 1; end
            end
        end
        
        if max_req_per_skill(s) > 0
            uygun_kisi_sayisi = sum(project.w_rs(:, s) >= 0.3 & project.skills(:, s) == 1);
            if uygun_kisi_sayisi < max_req_per_skill(s)
                eksik = max_req_per_skill(s) - uygun_kisi_sayisi;
                yetersizler = find(project.skills(:, s) == 0 | project.w_rs(:, s) < 0.3);
                
                if length(yetersizler) < eksik
                    yetersizler = 1:num_workers; 
                end
                
                for k = 1:eksik
                    secilen = yetersizler(k);
                    project.skills(secilen, s) = 1; 
                    project.w_rs(secilen, s) = 0.6 + 0.3 * rand(); 
                end
            end
        end
    end

    project.M = cell(project.num_tasks, 1);
    
    for i = 1:project.num_tasks
        req = project.req(i, :);
        
        if sum(req) == 0 
            mod_struct.assigned_workers = [];
            mod_struct.d_im = 0;
            mod_struct.c_im = 0;
            project.M{i} = [mod_struct];
            continue;
        end
        
        valid_workers_for_skill = cell(1, num_skills);
        for s = 1:num_skills
            if req(s) > 0
                valid_workers_for_skill{s} = find(project.skills(:, s) == 1 & project.w_rs(:, s) >= project.l_is(i, s))';
            end
        end
        
        max_modes = 10;
        modes_generated = 0;
        valid_modes = [];
        deneme = 0;
        
        while modes_generated < max_modes && deneme < 1000
            deneme = deneme + 1;
            selected_team = [];
            isValid = true;
            
            for s = 1:num_skills
                if req(s) > 0
                    havuz = valid_workers_for_skill{s};
                    if length(havuz) < req(s)
                        isValid = false; break; 
                    end
                    secilenler = havuz(randperm(length(havuz), req(s)));
                    selected_team = [selected_team, secilenler];
                end
            end
            
            if isValid && length(unique(selected_team)) == length(selected_team)
                [d_im, c_im_total] = mod_metrikleri_hesapla(project, i, req, selected_team, num_skills);
                
                mod_struct.assigned_workers = selected_team;
                mod_struct.d_im = d_im;
                mod_struct.c_im = c_im_total; 
                valid_modes = [valid_modes, mod_struct];
                modes_generated = modes_generated + 1;
            end
        end
        
        if isempty(valid_modes)
            selected_team = [];
            kullanilanlar = [];
            for s = 1:num_skills
                if req(s) > 0
                    havuz = valid_workers_for_skill{s};
                    musait_havuz = setdiff(havuz, kullanilanlar);
                    
                    if length(musait_havuz) >= req(s)
                        secilenler = musait_havuz(1:req(s)); 
                        selected_team = [selected_team, secilenler];
                        kullanilanlar = [kullanilanlar, secilenler];
                    else
                        eksik_sayisi = req(s) - length(musait_havuz);
                        secilenler = musait_havuz;
                        
                        bosta_olanlar = setdiff(1:project.num_workers, kullanilanlar);
                        bosta_kalan_musaitler = setdiff(bosta_olanlar, musait_havuz);
                        
                        if length(bosta_kalan_musaitler) >= eksik_sayisi
                            acil_isciler = bosta_kalan_musaitler(1:eksik_sayisi);
                            
                            project.skills(acil_isciler, s) = 1;
                            project.w_rs(acil_isciler, s) = project.l_is(i, s) + 0.1;
                            
                            secilenler = [secilenler, acil_isciler];
                            selected_team = [selected_team, secilenler];
                            kullanilanlar = [kullanilanlar, secilenler];
                        else
                            error('Matematiksel kilitlenme: Gorev %d, Beceri %d icin atayacak hic insan kalmadi.', i, s);
                        end
                    end
                end
            end
            
            [d_im, c_im_total] = mod_metrikleri_hesapla(project, i, req, selected_team, num_skills);
            mod_struct.assigned_workers = selected_team;
            mod_struct.d_im = d_im;
            mod_struct.c_im = c_im_total; 
            valid_modes = [mod_struct];
        end
        
        project.M{i} = valid_modes;
    end
end

function [d_im, c_im_total] = mod_metrikleri_hesapla(project, i, req, selected_team, num_skills)
    v_ims_total = 0;
    c_im_total = 0;
    idx = 1;
    for s = 1:num_skills
        if req(s) > 0
            for k = 1:req(s)
                worker = selected_team(idx);
                w_val = project.w_rs(worker, s);
                h_val = project.h_is(i, s);
                v_ims_total = v_ims_total + w_val;
                delta_isr = max(0, h_val - w_val) / h_val;
                c_im_total = c_im_total + delta_isr; 
                idx = idx + 1;
            end
        end
    end
    W_is = project.durations(i) * sum(req); 
    d_im = max(1, ceil(W_is / v_ims_total));
end