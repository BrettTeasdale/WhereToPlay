# Where to Play

A web app for working through the Market Opportunity Navigator, the three
worksheets from *Where to Play* by Marc Gruber and Sharon Tal. Each project is
one run through the worksheets for a venture or a technology.

1. **Opportunity set** (worksheet 1). List the venture's core abilities, the
   applications they allow and the customers who may need them, narrowing
   customers into segments. An application with a customer is a market
   opportunity; the bag beside a customer places it in the Market Opportunity
   Set.
2. **Attractiveness** (worksheet 2), on two pages. Rate each opportunity's
   potential and challenge on three factors apiece, with notes. The overall
   ratings follow the factors until one is set by hand, and place the
   opportunity on the Attractiveness Map.
   - **Preliminary attractiveness** is the first assessment, from desk
     research, observable market evidence, existing knowledge and informed
     assumptions.
   - **Attractiveness after research** is the assessment made again after
     customer research. It keeps its own ratings and notes, shows the
     preliminary rating beside each factor, and marks on the map where the
     preliminary assessment had placed an opportunity that has since moved.
3. **Agile focus** (worksheet 3). Choose the primary market opportunity, judge
   how the others relate to it, mark backup and growth options and decide what
   to pursue now, keep open or place in storage. The Agile Focus Dartboard
   draws the result. An opportunity counts here as its assessment after
   customer research places it, or as the preliminary one does until then.

Everything is saved as it is entered. There is no sign-in: whoever can reach
the server sees every project.

## Running it

It needs Elixir and nothing else; the database is a SQLite file.

    mix setup
    mix phx.server

Then open [localhost:4000](http://localhost:4000). Set `PORT` to use another
port. In development the data lives in `wheretoplay_dev.db` at the top of the
repository.

`mix precommit` compiles with warnings as errors, formats and runs the tests.

## How it is built

Phoenix LiveView on Ash, with AshSqlite for storage.

- `Wheretoplay.Navigator` is the one Ash domain: projects, abilities,
  applications, customers, opportunities and assessments. An opportunity
  belongs to a customer, and through the customer to an application. It has
  two assessments, one for each stage of worksheet 2.
- `Wheretoplay.Navigator.Workspace` reads a whole project and lays it out the
  way the pages show it. Every page reads it again after each change.
- `WheretoplayWeb.ProjectLive` holds one LiveView per worksheet, plus the
  project list.

After changing a resource, run `mix ash.codegen <name>` to write the migration.

## Licence of the worksheets

The worksheets, and so the wording and structure this app takes from them, are
by Marc Gruber and Sharon Tal ([wheretoplay.co](https://www.wheretoplay.co))
and licensed under
[Creative Commons Attribution-NonCommercial-ShareAlike 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).
That licence does not allow commercial use, and asks that adaptations be shared
under the same terms.
