{
  description = "A reproduckable database/datapipeline using duckdb";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    nixpkgs-26_05.url = "github:nixos/nixpkgs/release-26.05";
  };

  nixConfig = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-26_05,
    }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
        "x86_64-darwin"
      ];
      mkPkgs =
        system:
        import (if system == "x86_64-darwin" then nixpkgs-26_05 else nixpkgs) {
          inherit system;
          config = {
            allowUnfree = true;
            allowBroken = system == "x86_64-darwin";
          };
        };

      forEachPkgs = f: lib.genAttrs systems (system: f (mkPkgs system) system);
    in
    {
      packages = forEachPkgs (
        pkgs: system:
        let

          helper =
            name: value:
            pkgs.fetchzip {
              url = value.url;
              sha256 = value.hash;
              meta.description = value.description;
            };
          sourceData = builtins.fromJSON (builtins.readFile ./data.json);

          rawdata = builtins.mapAttrs helper (removeAttrs sourceData [ "indiv26" ]);

          indiv26 = pkgs.fetchzip {
            stripRoot = false;
            url = sourceData.indiv26.url;
            sha256 = sourceData.indiv26.hash;
            postFetch = "rm -f $out/by_date/itcont_2026_invalid_dates.txt";
          };

          duckdblatest = pkgs.callPackage ./duckdb.nix { };
        in
        rawdata
        // {
          inherit indiv26 duckdblatest;
        }
        // {
          dbbuild = pkgs.writeShellScriptBin "dbbuild--fec-2026" ''
            ./update.sh
            FILE=./database.db
            ls -l $FILE
            echo $(pwd)
            if [ -f "$FILE" ]; then
                    echo "your database exists" |
                            cowsay
            else
            echo "database building ... please wait 5 minutes" |
            cowsay
            nom build .#ingestme
            cp result/database.db ./
            chmod u+w database.db
            rm -rf result
            duckdb database.db < ./sql/intemediate/first_step.sql
            duckdb database.db < ./sql/intemediate/second_step.sql
            duckdb database.db < ./sql/mart/mart_s1.sql
            duckdb database.db < ./sql/mart/mart_s2.sql
            duckdb database.db < ./sql/mart/mart_s3.sql
            fi
          '';

          ingestme =
            pkgs.runCommand "ingestme"
              {
                nativeBuildInputs = with pkgs; [ duckdb ];
              } # bash

              ''
                mkdir -p $out
                duckdb $out/database.db -c "
                create schema stg;
                create view stg.committee_master as select *
                from read_csv('${self.packages.${system}.cm26}/cm.txt',all_varchar=true,header=false,ignore_errors=true);

                create view stg.candidate_summary as select *
                from read_csv('${
                  self.packages.${system}.weball26
                }/weball26.txt',all_varchar=true,header=false,ignore_errors=true);

                create view stg.one_commitee_to_another as select *
                from read_csv('${self.packages.${system}.oth26}/itoth.txt',all_varchar=true,header=false,ignore_errors=true);

                create view stg.individual_contributions as select *
                from read_csv('${indiv26}/itcont.txt',all_varchar=true,header=false,ignore_errors=true);

                create view stg.committees_to_canidates_independent_expenditures as select *
                from read_csv('${
                  self.packages.${system}.pass226
                }/itpas2.txt',all_varchar=true,header=false,ignore_errors=true);

                create view stg.candidate_commitee_linkage as select *
                from read_csv('${self.packages.${system}.ccl26}/ccl.txt',all_varchar=true,header=false,ignore_errors=true);
                "
              '';

          ingestme_test =
            pkgs.runCommand "ingestme_test"
              {
                nativeBuildInputs = with pkgs; [ duckdblatest ];
              } # bash

              ''
                mkdir -p $out
                duckdb $out/database.db -c "
                create schema stg;
                create view stg.committee_master as select *
                from read_csv('${self.packages.${system}.cm26}/cm.txt',all_varchar=true,header=false,ignore_errors=true);

                create view stg.candidate_summary as select *
                from read_csv('${
                  self.packages.${system}.weball26
                }/weball26.txt',all_varchar=true,header=false,ignore_errors=true);

                create view stg.one_commitee_to_another as select *
                from read_csv('${self.packages.${system}.oth26}/itoth.txt',all_varchar=true,header=false,ignore_errors=true);

                create view stg.individual_contributions as select *
                from read_csv('${indiv26}/itcont.txt',all_varchar=true,header=false,ignore_errors=true);

                create view stg.committees_to_canidates_independent_expenditures as select *
                from read_csv('${
                  self.packages.${system}.pass226
                }/itpas2.txt',all_varchar=true,header=false,ignore_errors=true);

                create view stg.candidate_commitee_linkage as select *
                from read_csv('${self.packages.${system}.ccl26}/ccl.txt',all_varchar=true,header=false,ignore_errors=true);
                "
              '';
        }
      );

      #packages.default = self'.packages.bread-oven;
      devShells = forEachPkgs (
        pkgs: system:
        let
          myPythonPackages =
            ps: with ps; [
              numpy
              duckdb
              pandas
              keyring
            ];

          pythonEnv = pkgs.python3.withPackages myPythonPackages;

          myRPackages = with pkgs.rPackages; [
            reticulate
            hrbrthemes
            treemap
            DBI
            ggplot2
          ];
          sendb = pkgs.writeShellScriptBin "sendb" "psql -h localhost -d bread";

          duckdblatest = pkgs.callPackage ./duckdb.nix { };
        in
        {
          research = pkgs.mkShell {
            packages = with pkgs; [
              # Add the process-compose app in the devShell
              jq
              self.packages.${system}.dbbuild
              sendb
              duckdb
              nix-output-monitor
              cowsay
              pgcli
              sqlfluff
              pkgs.texliveSmall
              (
                (quarto.override {
                  extraPythonPackages = myPythonPackages;
                  extraRPackages = myRPackages;
                }).overrideAttrs
                  (oldAttrs: {
                    # Remove this overrideAttrs patch when fixed.
                    # See https://github.com/NixOS/nixpkgs/issues/519484#issuecomment-4667477454
                    postPatch = (oldAttrs.postPatch or "") + ''
                      substituteInPlace bin/quarto.js \
                        --replace-fail "syntax-highlighting" "highlight-style"
                    '';
                  })
              )
              (rWrapper.override { packages = myRPackages; })
              pythonEnv
            ];
            shellHook =
              #bash
              ''
                echo "Welcome to the fec-duckdb repo! You have  a variety of commands available to you.
                        - sendb : simply runs a sql script against your database database.db < sql_script.sql 
                        - dbbuild_2026_fec : builds out a database from the data pipelines.
                        - *quarto render election_analyst.qmd* : creates an html documnet from a .qmd file " |
                        cowsay

              '';
          };
          duckdb-tester = pkgs.mkShell {
            packages = with pkgs; [
             duckdblatest 
            ];
            inputsFrom = with self.devShells.${system};  [
              research
            ];
          };
        }
      );
    };
}
